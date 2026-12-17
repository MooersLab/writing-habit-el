;;; demo.el --- Make the README stills from a demo database  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Blaine Mooers

;;; Commentary:

;; Build a demo database of twelve weeks and write from it the history plot
;; and the weekly report that the README shows.  Run it from the repository
;; root:
;;
;;   emacs -Q -batch -L . -L ../writing-schedule -l tools/images/demo.el
;;
;; The plan of every week is examples/my-week.org.  The sessions are made
;; up: each planned block is kept, cut short, or missed by a fixed rule, so
;; two runs give the same database.  The files land in WH_IMG_DIR, which
;; defaults to /tmp/wh-images:
;;
;;   demo.db       the database
;;   history.png   the five-panel history plot (needs Python and matplotlib)
;;   report.org    the weekly report of the sixth week
;;   report.pdf    that report exported through LaTeX, when pdflatex is found

;;; Code:

(require 'writing-habit)
(require 'writing-habit-util)
(require 'ox-latex)

(defvar wh-img-root
  (expand-file-name "../../" (file-name-directory (or load-file-name buffer-file-name)))
  "The root of the writing-habit-el checkout.")

(defvar wh-img-dir
  (file-name-as-directory (or (getenv "WH_IMG_DIR") "/tmp/wh-images"))
  "The folder that receives the demo database and the stills.")

(defconst wh-img-first-monday "2026-01-19" "The Monday of the first demo week.")
(defconst wh-img-weeks 12 "The count of demo weeks.")

(defvar wh-img--seed 20260119 "The state of the fixed number sequence.")

(defun wh-img--next ()
  "Return the next number of a fixed sequence, from 0 up to 1."
  (setq wh-img--seed (% (+ (* wh-img--seed 1103515245) 12345) 2147483648))
  (/ (float wh-img--seed) 2147483648))

(defun wh-img--share (category week)
  "Return the share of a CATEGORY block kept in WEEK, counted from 0."
  (pcase category
    ("generative" (+ 0.50 (* 0.04 week)))
    ("editing" (+ 0.70 (* 0.15 (sin (* 0.9 week)))))
    (_ 1.0)))

(defun wh-img-fill-week (db monday week)
  "Add to DB the made-up sessions of the week of MONDAY, demo week WEEK."
  (dolist (b (sqlite-select
              db (concat "SELECT b.day, b.start_time, p.code, c.name, b.planned_min"
                         " FROM plan_block b JOIN project p USING (project_id)"
                         " JOIN category c USING (category_id)"
                         " WHERE b.week_start = ? ORDER BY b.day, b.start_time")
              (list monday)))
    (pcase-let ((`(,day ,_start ,code ,category ,planned) b))
      (let* ((share (wh-img--share category week))
             (kept (< (wh-img--next) (min 0.97 (+ 0.25 share))))
             (minutes (* 5 (round (* planned share (+ 0.85 (* 0.3 (wh-img--next)))) 5))))
        (when (and kept (> minutes 0))
          (writing-habit-track-add db :day day :project code :minutes minutes
                                   :category category))))))

(defun wh-img-build (path)
  "Write the demo database to PATH and return its open connection."
  (when (file-exists-p path) (delete-file path))
  (let ((db (writing-habit-db-connect path))
        (first (writing-habit-util-iso-to-day wh-img-first-monday)))
    (writing-habit-db-init db)
    (dotimes (week wh-img-weeks)
      (let ((monday (writing-habit-util-day-to-iso (+ first (* 7 week)))))
        (writing-habit-plan-import
         db (expand-file-name "examples/my-week.org" wh-img-root) monday)
        (wh-img-fill-week db monday week)))
    db))

(defun wh-img-run ()
  "Write the demo database, the history plot, and the weekly report."
  (make-directory wh-img-dir t)
  (let* ((db (wh-img-build (expand-file-name "demo.db" wh-img-dir)))
         (week (writing-habit-util-day-to-iso
                (+ (writing-habit-util-iso-to-day wh-img-first-monday) 35)))
         (org (expand-file-name "report.org" wh-img-dir)))
    (unwind-protect
        (progn
          (writing-habit-history-write-plots db (expand-file-name "history.png" wh-img-dir))
          (with-temp-file org
            (insert (writing-habit-report-week-string db week))))
      (writing-habit-db-close db))
    ;; The still is one page: no contents, author, or date, and each table
    ;; stays under its heading instead of floating to the next page.
    (when (executable-find "pdflatex")
      (with-current-buffer (find-file-noselect org)
        (let ((org-export-with-toc nil)
              (org-export-with-author nil)
              (org-export-with-date nil)
              (org-latex-packages-alist '(("" "float")))
              (org-latex-default-table-environment "tabular")
              (org-latex-hyperref-template "\\hypersetup{hidelinks}\n\\floatplacement{table}{H}\n"))
          (org-latex-export-to-pdf))))
    (message "Wrote the stills to %s" wh-img-dir)))

(wh-img-run)

;;; demo.el ends here
