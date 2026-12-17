;;; writing-habit-util.el --- Small helpers the modules share -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Blaine Mooers

;; Author: Blaine Mooers <blaine-mooers@ou.edu>
;; Maintainer: Blaine Mooers <blaine-mooers@ou.edu>
;; Version: 0.0.0
;; Keywords: convenience, tools, org
;; URL: https://github.com/MooersLab/writing-habit-el
;; SPDX-License-Identifier: GPL-3.0-or-later

;; This file is not part of GNU Emacs.

;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; Date, clock, and database helpers that several modules need.  Each used
;; to be copied into every module that called it.  This file requires no
;; other writing-habit module, so any of them can require it.

;;; Code:

(require 'calendar)

;;;; Dates and clocks

(defun writing-habit-util-iso-to-day (iso)
  "Return the absolute day number of the ISO date string ISO."
  (calendar-absolute-from-gregorian
   (list (string-to-number (substring iso 5 7))
         (string-to-number (substring iso 8 10))
         (string-to-number (substring iso 0 4)))))

(defun writing-habit-util-day-to-iso (day)
  "Return the absolute day number DAY as an ISO date string."
  (let ((date (calendar-gregorian-from-absolute day)))
    (format "%04d-%02d-%02d" (nth 2 date) (nth 0 date) (nth 1 date))))

(defun writing-habit-util-today ()
  "Return today as an ISO date string."
  (format-time-string "%Y-%m-%d"))

(defun writing-habit-util-clock-minute (clock)
  "Return the minute of the day of the HH:MM string CLOCK, or nil."
  (when (and clock (string-match "\\`\\([0-9]+\\):\\([0-9]+\\)" clock))
    (+ (* 60 (string-to-number (match-string 1 clock)))
       (string-to-number (match-string 2 clock)))))

;;;; Formatting

(defun writing-habit-util-hours-string (minutes)
  "Write MINUTES as 7 h 30 min, or 45 min, as the Python port does."
  (let ((hours (/ minutes 60)) (rest (% minutes 60)))
    (if (> hours 0) (format "%d h %02d min" hours rest) (format "%d min" rest))))

(defun writing-habit-util-ratio (actual planned)
  "Format ACTUAL over PLANNED to two places, or \"n/a\" when PLANNED is zero.
Every displayed ratio is computed here rather than read from the adherence
column of a view, because ROUND in SQL is not portable.  SQLite has changed
its rounding of a value such as 510/1200, which is exactly 0.425, so the
same database rendered on two machines produced two different pages and the
cross-port fixture failed on whichever machine did not write it."
  (if (and planned (> planned 0)) (format "%.2f" (/ (float actual) planned)) "n/a"))

;;;; Sorting

(defun writing-habit-util-key< (a b)
  "Compare the key lists A and B element by element.
Numbers compare by value, strings by `string<', and booleans as nil
before t."
  (catch 'done
    (while (or a b)
      (let ((x (car a)) (y (car b)))
        (cond ((and (numberp x) (numberp y))
               (unless (= x y) (throw 'done (< x y))))
              ((and (stringp x) (stringp y))
               (unless (string= x y) (throw 'done (string< x y))))
              (t (let ((x (if x 1 0)) (y (if y 1 0)))
                   (unless (= x y) (throw 'done (< x y)))))))
      (setq a (cdr a) b (cdr b)))
    nil))

;;;; The database

(defun writing-habit-util-db-objects (db)
  "Return the names of the tables and views of DB."
  (mapcar #'car (sqlite-select db "SELECT name FROM sqlite_master
 WHERE type IN ('table','view')")))

(defun writing-habit-util-table-p (db name)
  "Return non-nil when DB has a table called NAME."
  (sqlite-select db "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?"
                 (list name)))

(defun writing-habit-util-db-path ()
  "Return the habit database file, asking when none is known."
  (or (and (boundp 'writing-habit-dispatch--last-db) writing-habit-dispatch--last-db)
      (and (boundp 'writing-habit-default-db) writing-habit-default-db)
      (read-file-name "Habit database: " nil nil t)))

(provide 'writing-habit-util)
;;; writing-habit-util.el ends here
