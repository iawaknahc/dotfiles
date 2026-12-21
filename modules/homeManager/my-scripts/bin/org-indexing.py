#!/usr/bin/env python3
import argparse
import calendar
import datetime
import hashlib
import html
import json
import pathlib
import re
import sys
import textwrap
import typing
import unicodedata

import xapian

VALUE_SLOT_FILE_ORDER = 0
VALUE_SLOT_LEVEL = 1
VALUE_SLOT_PRIORITY = 2
VALUE_SLOT_SCHEDULED_DATE_START = 3
VALUE_SLOT_DEADLINE_DATE_START = 4
VALUE_SLOT_CLOSED_DATE_START = 5
VALUE_SLOT_FIRST_ACTIVE_DATE_START = 6
VALUE_SLOT_AGENDA_DATE_START = 7

# The length in bytes of the contents excerpt that snippet() aims for.
CONTENTS_SNIPPET_LENGTH = 200

# Private-use characters as highlight markers.
# Org text will not contain them, so splitting on them is safe.
HIGHLIGHT_START = "\ue000"
HIGHLIGHT_END = "\ue001"

# ANSI escape sequences: red foreground, and reset.
TERMINAL_RED = "\x1b[31m"
TERMINAL_RESET = "\x1b[0m"


# Unicode categories of word characters: letters, marks, numbers,
# and connector punctuation.
WORDCHAR_CATEGORIES = frozenset(
    # codespell:ignore-next-line
    {"Lu", "Ll", "Lt", "Lm", "Lo", "Mn", "Mc", "Me", "Nd", "Nl", "No", "Pc"}
)


class CaseFoldedField(xapian.FieldProcessor):
    """Boolean filter whose value is matched case-insensitively."""

    def __init__(self, prefix: str):
        super().__init__()
        self.prefix = prefix

    def __call__(self, value: bytes) -> xapian.Query:
        # The Python bindings pass the value as UTF-8 bytes.
        return xapian.Query(self.prefix + value.decode("utf-8").casefold())


class OrgHeadline(typing.TypedDict):
    filepath: str | None
    # The modification time of the file, in nanoseconds since the epoch.
    filepath_mtime_ns: int
    # The size of the file, in bytes.
    filepath_size: int
    filepath_hash: str
    begin: int
    headline_hash: str
    title: str
    contents: str
    level: int
    todo: str | None
    todo_type: str | None
    priority: str | None
    effective_tags: list[str]
    category: str
    is_archived: bool
    is_commented: bool
    is_footnote: bool
    scheduled_date_start: str | None
    deadline_date_start: str | None
    closed_date_start: str | None
    first_active_date_start: str | None


class SearchResultHighlight(typing.TypedDict):
    type: typing.Literal["title", "contents"]
    text: str
    ranges: list[tuple[int, int]]


class SearchResult(typing.TypedDict):
    headline: OrgHeadline
    highlights: list[SearchResultHighlight]


DATE_RANGE_HELP = (
    "use YYYY-MM-DD, YYYY-MM, YYYY, today, tomorrow, yesterday, "
    "or +N or -N followed by d, w, m or y"
)


def add_months(date: datetime.date, months: int) -> datetime.date:
    """Return DATE moved by MONTHS calendar months.

    A day that does not exist in the target month becomes its last day,
    e.g. 2026-01-31 plus one month is 2026-02-28."""
    years, month_index = divmod(date.month - 1 + months, 12)
    year = date.year + years
    month = month_index + 1
    day = min(date.day, calendar.monthrange(year, month)[1])
    return datetime.date(year, month, day)


def parse_date(text: str, today: datetime.date, is_end: bool) -> str:
    """Return the YYYY-MM-DD date that TEXT stands for, relative to TODAY.

    TEXT is YYYY-MM-DD, YYYY-MM, YYYY, today, tomorrow, yesterday,
    or an offset from today like -7d, +2w, -1m or +1y, in days, weeks,
    calendar months or years.
    YYYY-MM and YYYY are a whole month or year: their first day,
    or their last day if IS_END is true, as the end of a range.
    Raise ValueError if TEXT is none of these."""
    if re.fullmatch(r"[0-9]{4}-[0-9]{2}-[0-9]{2}", text):
        # Also rejects dates that do not exist, like 2026-02-30.
        return datetime.date.fromisoformat(text).isoformat()
    if m := re.fullmatch(r"([0-9]{4})-([0-9]{2})", text):
        year, month = int(m.group(1)), int(m.group(2))
        if not 1 <= month <= 12:
            raise ValueError(f"month must be in 01..12: {text!r}")
        day = calendar.monthrange(year, month)[1] if is_end else 1
        return datetime.date(year, month, day).isoformat()
    if re.fullmatch(r"[0-9]{4}", text):
        year = int(text)
        return (
            datetime.date(year, 12, 31) if is_end else datetime.date(year, 1, 1)
        ).isoformat()
    match text:
        case "today":
            return today.isoformat()
        case "tomorrow":
            return (today + datetime.timedelta(days=1)).isoformat()
        case "yesterday":
            return (today - datetime.timedelta(days=1)).isoformat()
    if m := re.fullmatch(r"([-+][0-9]+)([dwmy])", text):
        n = int(m.group(1))
        match m.group(2):
            case "d":
                return (today + datetime.timedelta(days=n)).isoformat()
            case "w":
                return (today + datetime.timedelta(weeks=n)).isoformat()
            case "m":
                return add_months(today, n).isoformat()
            case "y":
                return add_months(today, 12 * n).isoformat()
    raise ValueError(f"not a date: {text!r}")


class DateRangeProcessor(xapian.RangeProcessor):
    """Range of a date field, whose ends may be relative to today.

    The values in the slot are YYYY-MM-DD, so ranges compare as strings.
    Each end is converted by parse_date, so that 2026..2026-02 is
    2026-01-01..2026-02-28, for example.

    A Python exception cannot pass through the query parser, so an invalid
    end is appended to ERRORS, and the range is declined. The caller must
    check ERRORS after parsing."""

    def __init__(
        self,
        slot: int,
        prefix: str,
        today: datetime.date,
        errors: list[str],
    ):
        super().__init__(slot, prefix)
        self.slot = slot
        self.prefix = prefix
        self.today = today
        self.errors = errors

    def __call__(self, begin: bytes, end: bytes) -> xapian.Query:
        # The Python bindings pass the ends as UTF-8 bytes, without the prefix.
        begin_text = begin.decode("utf-8")
        end_text = end.decode("utf-8")
        try:
            begin_date = (
                parse_date(begin_text, self.today, is_end=False) if begin_text else None
            )
            end_date = (
                parse_date(end_text, self.today, is_end=True) if end_text else None
            )
        except ValueError as e:
            self.errors.append(
                f"{self.prefix}{begin_text}..{end_text}: {e}; {DATE_RANGE_HELP}"
            )
            return xapian.Query(xapian.Query.OP_INVALID)
        if begin_date is not None and end_date is not None:
            return xapian.Query(
                xapian.Query.OP_VALUE_RANGE, self.slot, begin_date, end_date
            )
        if begin_date is not None:
            return xapian.Query(xapian.Query.OP_VALUE_GE, self.slot, begin_date)
        if end_date is not None:
            return xapian.Query(xapian.Query.OP_VALUE_LE, self.slot, end_date)
        # Both ends are empty, as in agenda:.., which matches every document.
        # The query of the empty term is Query.MatchAll, which the bindings
        # add at runtime, so type checkers do not know about it.
        return xapian.Query("")


def make_stemmer() -> xapian.Stem:
    stemmer = xapian.Stem(
        # Martin Porter's 2002 version of this stemmer.
        "en",
        # Throw if the previous argument is an invalid language.
        False,
    )
    return stemmer


def make_term_generator() -> xapian.TermGenerator:
    stemmer = make_stemmer()
    term_generator = xapian.TermGenerator()
    # Support CJK.
    term_generator.set_flags(xapian.TermGenerator.FLAG_NGRAMS)
    term_generator.set_stemming_strategy(xapian.TermGenerator.STEM_SOME_FULL_POS)
    term_generator.set_stopper_strategy(xapian.TermGenerator.STOP_NONE)
    term_generator.set_stemmer(stemmer)
    return term_generator


class FileRecord(typing.TypedDict):
    """What the index knows about an indexed file, stored as metadata.

    It is the state of the file when its headlines were indexed,
    so that a caller can tell whether the file has changed since."""

    filepath: str
    filepath_mtime_ns: int
    filepath_size: int
    filepath_hash: str


# The prefix of the metadata keys of FileRecord.
FILE_RECORD_KEY_PREFIX = "file:"


def hash_filepath(filepath: str) -> str:
    """Return a short, fixed-length stand-in for FILEPATH.

    Xapian limits terms to 245 bytes and metadata keys to about 250 bytes,
    which a long path could exceed, especially with CJK names."""
    return hashlib.sha256(filepath.encode("utf-8")).hexdigest()


def get_file_record_key(filepath: str) -> str:
    return FILE_RECORD_KEY_PREFIX + hash_filepath(filepath)


def get_filepath_term(filepath: str) -> str:
    """Return the term that all headlines of FILEPATH have."""
    return "P:" + hash_filepath(filepath)


def get_file_order(path: str, begin: int) -> bytes:
    return path.encode("utf-8") + b"\0" + xapian.sortable_serialise(begin)


def cmd_index(args: argparse.Namespace):
    action = (
        xapian.DB_CREATE_OR_OVERWRITE if args.overwrite else xapian.DB_CREATE_OR_OPEN
    )
    pathlib.Path(args.database).parent.mkdir(parents=True, exist_ok=True)
    database = xapian.WritableDatabase(
        args.database,
        action | xapian.DB_BACKEND_GLASS,
        8192,
    )
    term_generator = make_term_generator()
    recorded_filepaths: set[str] = set()

    for line in sys.stdin:
        line = line.rstrip("\n")
        headline: OrgHeadline = json.loads(line)

        filepath = headline["filepath"]
        # There is no way to evict a headline without a filepath.
        # So we do not index a headline without a filepath.
        if filepath is None:
            continue

        # Record the file once, from its first headline.
        # All headlines of a file carry the same file fields.
        if filepath not in recorded_filepaths:
            recorded_filepaths.add(filepath)
            file_record: FileRecord = {
                "filepath": filepath,
                "filepath_mtime_ns": headline["filepath_mtime_ns"],
                "filepath_size": headline["filepath_size"],
                "filepath_hash": headline["filepath_hash"],
            }
            database.set_metadata(
                get_file_record_key(filepath),
                json.dumps(file_record, ensure_ascii=False, separators=(",", ":")),
            )

        doc = xapian.Document()
        term_generator.set_document(doc)

        doc.add_boolean_term(get_filepath_term(filepath))
        # Headlines in archive files are not tagged with the archive tag,
        # so this is how they are told apart, see --archives of search.
        if filepath.endswith(".org_archive"):
            doc.add_boolean_term("XIS:archive_file")
        doc.add_value(
            VALUE_SLOT_FILE_ORDER, get_file_order(filepath, headline["begin"])
        )
        doc.add_boolean_term(f"Q:{headline['headline_hash']}")

        title = headline["title"]
        term_generator.index_text(title, 1, "S")
        term_generator.increase_termpos()
        term_generator.index_text(headline["contents"], 1)
        term_generator.increase_termpos()

        level = headline["level"]
        doc.add_boolean_term(f"XLEVEL:{level}")
        doc.add_value(VALUE_SLOT_LEVEL, xapian.sortable_serialise(level))

        if todo := headline["todo"]:
            doc.add_boolean_term(f"XTODO:{todo.casefold()}")
            doc.add_boolean_term("XHAS:todo")
            todo_type = headline["todo_type"]
            match todo_type:
                case "TODO":
                    doc.add_boolean_term("XIS:todo")
                case "DONE":
                    doc.add_boolean_term("XIS:done")

        if priority := headline["priority"]:
            doc.add_boolean_term(f"XPRIORITY:{priority}")
            doc.add_boolean_term("XHAS:priority")
            doc.add_value(VALUE_SLOT_PRIORITY, priority)

        effective_tags = headline["effective_tags"]
        if len(effective_tags) > 0:
            doc.add_boolean_term("XHAS:tag")
        for tag in effective_tags:
            doc.add_boolean_term(f"XTAG:{tag.casefold()}")

        doc.add_boolean_term(f"XCATEGORY:{headline['category'].casefold()}")
        if headline["is_archived"]:
            doc.add_boolean_term("XIS:archived")
        if headline["is_commented"]:
            doc.add_boolean_term("XIS:commented")
        if headline["is_footnote"]:
            doc.add_boolean_term("XIS:footnote")

        agenda_dates = []
        if scheduled_date_start := headline["scheduled_date_start"]:
            agenda_dates.append(scheduled_date_start)
            doc.add_boolean_term(f"XSCHEDULED_DATE_START:{scheduled_date_start}")
            doc.add_boolean_term("XHAS:scheduled")
            doc.add_value(VALUE_SLOT_SCHEDULED_DATE_START, scheduled_date_start)
        if deadline_date_start := headline["deadline_date_start"]:
            agenda_dates.append(deadline_date_start)
            doc.add_boolean_term(f"XDEADLINE_DATE_START:{deadline_date_start}")
            doc.add_boolean_term("XHAS:deadline")
            doc.add_value(VALUE_SLOT_DEADLINE_DATE_START, deadline_date_start)
        if closed_date_start := headline["closed_date_start"]:
            doc.add_boolean_term(f"XCLOSED_DATE_START:{closed_date_start}")
            doc.add_boolean_term("XHAS:closed")
            doc.add_value(VALUE_SLOT_CLOSED_DATE_START, closed_date_start)
        if first_active_date_start := headline["first_active_date_start"]:
            agenda_dates.append(first_active_date_start)
            doc.add_boolean_term(f"XFIRST_ACTIVE_DATE_START:{first_active_date_start}")
            doc.add_boolean_term("XHAS:timestamp")
            doc.add_value(VALUE_SLOT_FIRST_ACTIVE_DATE_START, first_active_date_start)
        agenda_dates = sorted(agenda_dates)
        if len(agenda_dates) > 0:
            earliest_agenda_date = agenda_dates[0]
            doc.add_boolean_term(f"XAGENDA_DATE_START:{earliest_agenda_date}")
            doc.add_boolean_term("XHAS:agenda")
            doc.add_value(VALUE_SLOT_AGENDA_DATE_START, earliest_agenda_date)

        doc.set_data(line)
        database.add_document(doc)
    database.close()


def cmd_delete(args: argparse.Namespace):
    pathlib.Path(args.database).parent.mkdir(parents=True, exist_ok=True)
    database = xapian.WritableDatabase(
        args.database,
        xapian.DB_CREATE_OR_OPEN | xapian.DB_BACKEND_GLASS,
        8192,
    )
    for filepath in args.filepaths:
        # Deleting a term that no document has is not an error.
        database.delete_document(get_filepath_term(filepath))
        # Setting an empty value deletes the key.
        database.set_metadata(get_file_record_key(filepath), "")
    # The deletions of all files are committed together.
    database.close()


def cmd_files(args: argparse.Namespace):
    try:
        database = xapian.Database(args.database, xapian.DB_OPEN)
    except xapian.DatabaseNotFoundError:
        # No database yet, so no file has been indexed.
        return
    for key in database.metadata_keys(FILE_RECORD_KEY_PREFIX):  # ty: ignore[missing-attribute]  # pyrefly: ignore[missing-attribute]
        file_record: FileRecord = json.loads(database.get_metadata(key))
        print(json.dumps(file_record, ensure_ascii=False, separators=(",", ":")))


def parse_snippet(snippet: bytes) -> tuple[str, list[tuple[int, int]]]:
    """Split the output of snippet() into plain text and highlight ranges.

    The ranges are [start, end) in characters of the returned text.
    snippet() escapes the text for HTML, so it is unescaped here."""
    text = ""
    ranges: list[tuple[int, int]] = []
    parts = snippet.decode("utf-8").replace(HIGHLIGHT_END, HIGHLIGHT_START)
    for i, part in enumerate(parts.split(HIGHLIGHT_START)):
        part = html.unescape(part)
        # Odd parts are between a start and an end marker.
        if i % 2 == 1:
            if ranges and ranges[-1][1] == len(text):
                # Merge adjacent ranges, e.g. CJK n-grams are marked one by one.
                ranges[-1] = (ranges[-1][0], len(text) + len(part))
            else:
                ranges.append((len(text), len(text) + len(part)))
        text += part
    return text, ranges


def highlight_title(
    mset: xapian.MSet, stemmer: xapian.Stem, title: str
) -> list[tuple[int, int]]:
    """Return the highlight ranges in TITLE, in characters of TITLE."""
    snippet = mset.snippet(
        title,
        # Large enough to never cut the title.
        len(title.encode("utf-8")) + 1,
        stemmer,
        xapian.MSet.SNIPPET_EXHAUSTIVE | xapian.MSet.SNIPPET_NGRAMS,
        HIGHLIGHT_START,
        HIGHLIGHT_END,
        "",
    )
    text, ranges = parse_snippet(snippet)
    # snippet() trims some characters, like whitespace and *, from both ends.
    # The rest is kept verbatim, so find where it is in TITLE.
    offset = title.find(text)
    if offset < 0:
        raise ValueError(f"snippet() changed the title: {title!r} -> {text!r}")
    return [(start + offset, end + offset) for start, end in ranges]


def highlight_contents(
    mset: xapian.MSet, stemmer: xapian.Stem, contents: str
) -> tuple[str, list[tuple[int, int]]]:
    """Return an excerpt of CONTENTS and the highlight ranges in it.

    The excerpt is empty if nothing in CONTENTS matches."""
    snippet = mset.snippet(
        contents,
        CONTENTS_SNIPPET_LENGTH,
        stemmer,
        xapian.MSet.SNIPPET_BACKGROUND_MODEL
        | xapian.MSet.SNIPPET_EXHAUSTIVE
        | xapian.MSet.SNIPPET_EMPTY_WITHOUT_MATCH
        | xapian.MSet.SNIPPET_NGRAMS,
        HIGHLIGHT_START,
        HIGHLIGHT_END,
        "…",
    )
    return parse_snippet(snippet)


def mark_ranges(text: str, ranges: list[tuple[int, int]]) -> str:
    """Return TEXT with each of RANGES colored red for a terminal.

    Return TEXT unchanged if stdout is not a terminal."""
    if not sys.stdout.isatty():
        return text
    # From the last range to the first, so earlier positions stay valid.
    for start, end in sorted(ranges, reverse=True):
        text = (
            text[:start] + TERMINAL_RED + text[start:end] + TERMINAL_RESET + text[end:]
        )
    return text


def mset_to_search_results(mset: xapian.MSet) -> list[SearchResult]:
    # Must be the stemmer that the query parser used.
    stemmer = make_stemmer()
    search_results: list[SearchResult] = []
    for m in mset:  # ty: ignore[not-iterable]  # pyrefly: ignore[not-iterable]
        headline: OrgHeadline = json.loads(m.document.get_data())
        highlights: list[SearchResultHighlight] = []

        title = headline["title"]
        if title_ranges := highlight_title(mset, stemmer, title):
            highlights.append({"type": "title", "text": title, "ranges": title_ranges})

        contents_text, contents_ranges = highlight_contents(
            mset, stemmer, headline["contents"]
        )
        if contents_ranges:
            highlights.append(
                {"type": "contents", "text": contents_text, "ranges": contents_ranges}
            )

        search_results.append({"headline": headline, "highlights": highlights})
    return search_results


def is_east_asian_wordchar(ch: str) -> bool:
    """Return True if character is a wide, fullwidth or halfwidth word character.

    These are the characters of scripts written without spaces between words,
    such as Han, kana, and Hangul, plus fullwidth and halfwidth forms.
    With FLAG_NGRAMS, Xapian indexes them as n-grams."""
    return (
        unicodedata.east_asian_width(ch) in ("W", "F", "H")
        and unicodedata.category(ch) in WORDCHAR_CATEGORIES
    )


def quote_east_asian_runs(query_string: str) -> str:
    """Wrap each run of East Asian word characters in double quotes.

    With FLAG_NGRAMS, an unquoted run like 電話號碼 matches its pairs of
    characters anywhere in a field, in any order. A quoted run is a phrase,
    so it matches only the characters in a row, like an English word.

    Text inside double quotes typed by the user is already a phrase,
    so it is left alone."""
    out: list[str] = []
    run: list[str] = []
    in_quotes = False
    for ch in query_string:
        if not in_quotes and is_east_asian_wordchar(ch):
            run.append(ch)
            continue
        if run:
            out.append('"' + "".join(run) + '"')
            run.clear()
        if ch == '"':
            in_quotes = not in_quotes
        out.append(ch)
    if run:
        out.append('"' + "".join(run) + '"')
    return "".join(out)


def cmd_search(args: argparse.Namespace):
    format: typing.Literal["text", "ndjson"] = args.format
    database = xapian.Database(
        args.database,
        xapian.DB_OPEN,
    )
    stemmer = make_stemmer()
    enquire = xapian.Enquire(database)
    # False means not in reversed order.
    enquire.set_sort_by_relevance_then_value(VALUE_SLOT_FILE_ORDER, False)

    query_string = str.join(" ", args.query)

    query_parser = xapian.QueryParser()
    query_parser.set_stemmer(stemmer)
    query_parser.set_database(database)
    query_parser.set_stemming_strategy(xapian.QueryParser.STEM_SOME)
    query_parser.set_default_op(xapian.Query.OP_AND)

    query_parser.add_prefix("", "")
    query_parser.add_prefix("", "S")
    # snippet() does not support prefix.
    # For the query "title:word", word will not be highlighted.
    # To avoid this issue, we do not support prefix.
    # Prefix, therefore, is for boolean query only.
    # query_parser.add_prefix("title", "S")

    # Empty string means multiple is: are AND-ed.
    query_parser.add_boolean_prefix("is:", "XIS:", "")
    # Empty string means multiple has: are AND-ed.
    query_parser.add_boolean_prefix("has:", "XHAS:", "")

    query_parser.add_boolean_prefix("level:", "XLEVEL:")
    query_parser.add_rangeprocessor(
        xapian.NumberRangeProcessor(VALUE_SLOT_LEVEL, "level:")
    )

    todo_field = CaseFoldedField("XTODO:")
    query_parser.add_boolean_prefix("todo:", todo_field)

    query_parser.add_boolean_prefix("priority:", "XPRIORITY:")
    query_parser.add_rangeprocessor(
        xapian.RangeProcessor(VALUE_SLOT_PRIORITY, "priority:")
    )

    category_field = CaseFoldedField("XCATEGORY:")
    query_parser.add_boolean_prefix("category:", category_field)

    # Empty string means multiple tag: are AND-ed.
    tag_field = CaseFoldedField("XTAG:")
    query_parser.add_boolean_prefix("tag:", tag_field, "")

    # The date range processors record invalid dates here, see DateRangeProcessor.
    date_errors: list[str] = []
    today = datetime.date.today()
    # Keep references to the processors, as with CaseFoldedField:
    # the parser does not own the Python objects.
    date_range_processors: list[DateRangeProcessor] = []
    for field, term_prefix, slot in [
        ("scheduled:", "XSCHEDULED_DATE_START:", VALUE_SLOT_SCHEDULED_DATE_START),
        ("deadline:", "XDEADLINE_DATE_START:", VALUE_SLOT_DEADLINE_DATE_START),
        ("closed:", "XCLOSED_DATE_START:", VALUE_SLOT_CLOSED_DATE_START),
        ("timestamp:", "XFIRST_ACTIVE_DATE_START:", VALUE_SLOT_FIRST_ACTIVE_DATE_START),
        ("agenda:", "XAGENDA_DATE_START:", VALUE_SLOT_AGENDA_DATE_START),
    ]:
        query_parser.add_boolean_prefix(field, term_prefix)
        date_range_processor = DateRangeProcessor(slot, field, today, date_errors)
        date_range_processors.append(date_range_processor)
        query_parser.add_rangeprocessor(date_range_processor)

    # Apply to FLAG_PARTIAL, FLAG_WILDCARD, and FLAG_FUZZY.
    query_parser.set_max_expansion(100, xapian.Query.WILDCARD_LIMIT_MOST_FREQUENT)

    try:
        query = query_parser.parse_query(
            quote_east_asian_runs(query_string),
            xapian.QueryParser.FLAG_NGRAMS
            | xapian.QueryParser.FLAG_PARTIAL
            | xapian.QueryParser.FLAG_PHRASE
            | xapian.QueryParser.FLAG_LOVEHATE
            | xapian.QueryParser.FLAG_BOOLEAN
            | xapian.QueryParser.FLAG_PURE_NOT,
        )
    except xapian.QueryParserError as e:
        print(e.get_msg(), file=sys.stderr)
        sys.exit(1)
    if date_errors:
        print(str.join("\n", date_errors), file=sys.stderr)
        sys.exit(1)

    # Exclude archives and commented trees from the parsed query as a whole,
    # so that the query string cannot change what is excluded,
    # e.g. by ending with NOT.
    excluded: list[xapian.Query] = []
    match args.archives:
        case "none":
            excluded += [
                xapian.Query("XIS:archived"),
                xapian.Query("XIS:archive_file"),
            ]
        case "trees":
            excluded += [xapian.Query("XIS:archive_file")]
        case "all":
            pass
    match args.commented:
        case "exclude":
            excluded += [xapian.Query("XIS:commented")]
        case "include":
            pass
    if excluded:
        query = xapian.Query(
            xapian.Query.OP_AND_NOT,
            query,
            xapian.Query(xapian.Query.OP_OR, excluded),
        )

    enquire.set_query(query)
    mset = enquire.get_mset(0, args.limit)
    search_results: list[SearchResult] = mset_to_search_results(mset)
    match format:
        case "ndjson":
            for search_result in search_results:
                print(
                    json.dumps(
                        search_result,
                        ensure_ascii=False,
                        indent=None,
                        separators=(",", ":"),
                    )
                )
        case "text":
            for search_result in search_results:
                headline = search_result["headline"]
                level = headline["level"]

                title = headline["title"]
                contents = None
                for highlight in search_result["highlights"]:
                    match highlight["type"]:
                        case "title":
                            title = mark_ranges(title, highlight["ranges"])
                        case "contents":
                            contents = mark_ranges(
                                highlight["text"], highlight["ranges"]
                            )

                filepath = headline["filepath"]
                begin = headline["begin"]
                print(filepath)
                print(f"  {begin} {'*' * level} {title}")
                if contents is not None:
                    print(textwrap.indent(contents, "    "))


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Index and search Org headlines.")
    parser.add_argument(
        "--database",
        # argparse also applies type to a string default, so the default is expanded too.
        type=lambda s: str(pathlib.Path(s).expanduser()),
        default="~/.emacs.d/org-indexing/org-indexing.xapian",
        help="path to the Xapian database (default: %(default)s)",
    )

    subparsers = parser.add_subparsers(dest="command", required=True)
    index_parser = subparsers.add_parser(
        "index",
        help="index headlines read from stdin as NDJSON, one OrgHeadline per line",
    )
    index_parser.add_argument(
        "--overwrite",
        action="store_true",
        help="discard the existing database before indexing",
    )
    index_parser.set_defaults(func=cmd_index)

    delete_parser = subparsers.add_parser(
        "delete",
        help="delete the headlines and the file records of files",
    )
    delete_parser.add_argument(
        "filepaths",
        nargs="+",
        metavar="FILEPATH",
        help="a file path, exactly as in the indexed headlines",
    )
    delete_parser.set_defaults(func=cmd_delete)

    files_parser = subparsers.add_parser(
        "files",
        help="print the record of every indexed file as NDJSON, one FileRecord per line",
    )
    files_parser.set_defaults(func=cmd_files)

    search_parser = subparsers.add_parser("search", help="search headlines")
    search_parser.add_argument(
        "--limit",
        type=int,
        default=1000,
        help="maximum number of results (default: %(default)s)",
    )
    search_parser.add_argument(
        "--format",
        default="text",
        choices=["text", "ndjson"],
    )
    search_parser.add_argument(
        "--archives",
        default="all",
        choices=["none", "trees", "all"],
        help=(
            "which archives to search, like org-agenda-archives-mode: "
            "none excludes archived trees (is:archived) and archive files "
            "(is:archive_file), trees excludes archive files, "
            "and all excludes nothing (default: %(default)s)"
        ),
    )
    search_parser.add_argument(
        "--commented",
        default="include",
        choices=["include", "exclude"],
        help=(
            "whether to search commented trees (is:commented), "
            "like org-agenda-skip-comment-trees (default: %(default)s)"
        ),
    )
    search_parser.add_argument(
        "query",
        nargs="*",
        help="Xapian query; multiple arguments are joined with spaces",
    )
    search_parser.set_defaults(func=cmd_search)

    return parser.parse_args()


def main():
    args = parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
