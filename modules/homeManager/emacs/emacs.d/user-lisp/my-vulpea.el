;;; my-vulpea.el --- my-vulpea.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'url-parse)
(require 'vulpea-db-query)
(require 'vulpea-schema)
(require 'my-holidays)

;;;; Integration with calendar
(defun my/vulpea--note-get-date (note name)
  "Get a Gregorian date from NOTE at meta NAME.

Return nil if NAME is unavailable.
Return (MONTH DAY nil) if YEAR is 1583.
Return (MONTH DAY YEAR) otherwise."
  (when-let* ((value (vulpea-note-meta-get note name))
              (decoded-time (org-parse-time-string value))
              (year (nth 5 decoded-time))
              (month (nth 4 decoded-time))
              (day (nth 3 decoded-time)))
    (list month day (if (eql year 1583) nil year))))

;;;###autoload
(defun my/vulpea-holiday-birth-and-death ()
  "A holiday expression that fetches contacts from the vulpea database."
  (let* ((notes (vulpea-db-query (lambda (note)
                                   (and (vulpea-note-tagged-any-p note "contact")
                                        (or (vulpea-note-meta-get note "birthday")
                                            (vulpea-note-meta-get note "death_date"))))))
         (persons (seq-map (lambda (note)
                             (let* ((name (vulpea-note-title note))
                                    (birthday (my/vulpea--note-get-date note "birthday"))
                                    (death-date (my/vulpea--note-get-date note "death_date")))
                               (list :name name :birthday birthday :death-date death-date)))
                           notes))
         (holidays (seq-mapcat (lambda (person)
                                 (my/holiday-birth-and-death
                                  (plist-get person :name)
                                  (plist-get person :birthday)
                                  (plist-get person :death-date)))
                               persons)))
    (my/holiday-sort holidays)))

;;;; Integration with MapLibre GL
(defun my/vulpea--location-to-geojson-feature (note)
  "Convert NOTE into a GeoJSON Feature."
  `(:type
    "Feature"
    :geometry
    (:type
     "Point"
     :coordinates
     [,(vulpea-note-meta-get note "longitude" 'number)
      ,(vulpea-note-meta-get note "latitude" 'number)])
    :properties
    (:title
     ,(vulpea-note-title note)
     :kind
     ,(vulpea-note-meta-get note "location_kind"))))

;;;###autoload
(defun my/vulpea-geojson ()
  "Convert notes into a GeoJSON FeatureCollection."
  (let* ((notes (vulpea-db-query (lambda (note)
                                   (vulpea-schema-applies-p note 'location))))
         (features (seq-map #'my/vulpea--location-to-geojson-feature notes))
         (features (seq-into features 'vector))
         (feature-collection `(:type
                               "FeatureCollection"
                               :features
                               ,features)))
    (json-serialize feature-collection)))

;;;###autoload
(defun my/vulpea-google-map-json-to-location ()
  "Convert the region into a location.

The region must be a JSON object with the following properties
- title
- formattedAddress
- url

The URL must be a Google Map place URL, in this format
\"https://www.google.com/maps/place/TITLE/@LATITUDE,LONGITUDE,ZOOMz/...\"."
  (interactive)
  (unless (region-active-p)
    (user-error "This command must work on an active region"))
  (when (region-noncontiguous-p)
    (user-error "This command must work on a contiguous region"))
  (let* ((beg (region-beginning))
         (region-text (buffer-substring-no-properties (region-beginning) (region-end)))
         (plist (json-parse-string region-text :object-type 'plist))
         (title (plist-get plist :title))
         (location (plist-get plist :formattedAddress))
         (url (plist-get plist :url))
         (url-struct (url-generic-parse-url url))
         (path-and-query (url-path-and-query url-struct))
         (path (car path-and-query))
         (components (file-name-split path))
         (latitude-longitude-zoom (string-split (substring (nth 4 components) 1 -1) ","))
         (latitude (nth 0 latitude-longitude-zoom))
         (longitude (nth 1 latitude-longitude-zoom)))
    (replace-region-contents
     (region-beginning)
     (region-end)
     (format "* %s :location:
- location :: %s
- url :: %s
- latitude :: %s
- longitude :: %s
- location_kind :: landmark" title location url latitude longitude))
    (goto-char beg)
    (org-id-get-create)))

(provide 'my-vulpea)
;;; my-vulpea.el ends here
