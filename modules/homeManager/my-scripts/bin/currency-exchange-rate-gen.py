#!/usr/bin/env python3

import datetime
import json
import pathlib
import sys
import typing
import urllib.request
import xml.etree.ElementTree


class ExchangeRate(typing.TypedDict):
    currency: str
    # 1 BASE_CURRENCY is exchanged for RATE CURRENCY.
    rate: str


class ExchangeRates(typing.TypedDict):
    # ISO 8601 date string
    date: str
    base_currency: str
    rates: list[ExchangeRate]


def fetch_ecb_exchange_rates() -> ExchangeRates:
    """
    The daily exchange rate published by European Central Bank.

    See the homepage https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.en.html
    """
    with urllib.request.urlopen(
        "https://www.ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml"
    ) as a:
        bytes_: bytes = a.read()
        str = bytes_.decode()
        root = xml.etree.ElementTree.fromstring(str)
        time_node = root.find(
            ".//{http://www.ecb.int/vocabulary/2002-08-01/eurofxref}Cube[@time]"
        )
        assert time_node is not None
        date = datetime.date.fromisoformat(time_node.attrib["time"]).isoformat()
        exchange_rates: ExchangeRates = {
            "date": date,
            "base_currency": "EUR",
            "rates": [],
        }
        for e in root.findall(
            ".//{http://www.ecb.int/vocabulary/2002-08-01/eurofxref}Cube[@currency][@rate]"
        ):
            currency = e.attrib["currency"]
            rate = e.attrib["rate"]
            exchange_rates["rates"].append({"currency": currency, "rate": rate})
    return exchange_rates


def fetch_cbc_exchange_rates() -> ExchangeRates:
    """
    每一營業日新臺幣對美元銀行間成交之收盤匯率


    顯名聲明
    1. 提供機關：中央銀行 [日資料] [https://data.gov.tw/dataset/7232]
    2. 此開放資料依政府資料開放授權條款 (Open Government Data License) 進行公眾釋出，
       使用者於遵守本條款各項規定之前提下，得利用之。
    3. 政府資料開放授權條款：https://data.gov.tw/license
    """
    with urllib.request.urlopen(
        "https://cpx.cbc.gov.tw/api/OpenData/FTDOpenData_Day"
    ) as a:
        bytes_: bytes = a.read()
        str = bytes_.decode()
        root = json.loads(str)
        last = root[-1]
        date = datetime.date.fromisoformat(last["日期"]).isoformat()
        ntd_usd = last["NTD_USD"]
        return {
            "date": date,
            "base_currency": "USD",
            "rates": [{"currency": "TWD", "rate": ntd_usd}],
        }


def main():
    output_file = pathlib.Path(sys.argv[1])
    output_file.parent.mkdir(parents=True, exist_ok=True)
    ecb = fetch_ecb_exchange_rates()
    cbc = fetch_cbc_exchange_rates()
    combined = {"sources": [ecb, cbc]}
    with open(output_file, "w") as f:
        json.dump(combined, f, ensure_ascii=False, indent=2)
        # Add the EOF newline.
        print(file=f)


main()
