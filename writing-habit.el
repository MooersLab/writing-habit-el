;;; writing-habit.el --- Track and compare planned versus actual writing effort -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Blaine Mooers

;; Author: Blaine Mooers <blaine-mooers@ou.edu>
;; Maintainer: Blaine Mooers <blaine-mooers@ou.edu>
;; Version: 0.0.0
;; Package-Requires: ((emacs "29.1") (transient "0.4") (writing-schedule "0.6.0"))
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

;; writing-habit is the Emacs Lisp companion to the Python writing-habit
;; package and to writing-schedule.el.  It records the effort you actually
;; spent on academic writing and compares it against a weekly plan, sharing
;; one SQLite database (schema.sql) with the Python port, so either can read
;; what the other wrote.
;;
;; This file is the aggregator.  It pulls in the module files, adds an
;; initdb command, opens the menu of writing-habit-dispatch.el, and offers
;; a batch entry point so the toolkit runs from a shell or a Makefile the
;; way the Python argparse CLI does.
;;
;;   Modules: writing-habit-db, writing-habit-name, writing-habit-plan,
;;            writing-habit-track, writing-habit-compare, writing-habit-report.
;;
;; Interactive use: M-x writing-habit opens the menu.
;;
;; Batch use:
;;   emacs --batch -l writing-habit -f writing-habit-batch initdb --db habit.db
;;   emacs --batch -l writing-habit -f writing-habit-batch \
;;         plan import my-week.org --week 2026-01-19 --db habit.db
;;   emacs --batch -l writing-habit -f writing-habit-batch \
;;         track import actuals.csv --format csv --db habit.db
;;   emacs --batch -l writing-habit -f writing-habit-batch \
;;         track sync ~/6003TimeTracking/cb/mytime.db --db habit.db [--dry-run]
;;   emacs --batch -l writing-habit -f writing-habit-batch compare --week 2026-01-19 --db habit.db
;;   emacs --batch -l writing-habit -f writing-habit-batch \
;;         dashboard --week 2026-01-19 --out week.html --db habit.db
;;   emacs --batch -l writing-habit -f writing-habit-batch \
;;         history --from 2026-01-01 --to 2026-06-30 --db habit.db [--plot trend.png]
;;   emacs --batch -l writing-habit -f writing-habit-batch name 4gAAeAsA-gWW --table my-week.org
;;
;; Plan import additionally needs writing-schedule.el on the load-path; the
;; other commands do not.

;;; Code:

(require 'transient)
(require 'writing-habit-db)
(require 'writing-habit-name)
(require 'writing-habit-plan)
(require 'writing-habit-track)
(require 'writing-habit-compare)
(require 'writing-habit-report)
(require 'writing-habit-dashboard)
(require 'writing-habit-context)
(require 'writing-habit-seasons)
(require 'writing-habit-history)
(require 'writing-habit-table-auto)
(require 'writing-habit-dispatch)

(defconst writing-habit-version "0.0.0"
  "Version of the writing-habit Emacs Lisp package.")


;;;; Database creation

;;;###autoload
(defun writing-habit-initdb (db-file)
  "Create the schema and seed the activities in the database at DB-FILE.
Safe to run on an existing database."
  (interactive (list (read-file-name "Database file: ")))
  (let ((db (writing-habit-db-connect db-file)))
    (unwind-protect
        (progn (writing-habit-db-init db)
               (message "Initialized %s" db-file)
               db-file)
      (writing-habit-db-close db))))


;;;; Menu

;; The menu lives in writing-habit-dispatch.el.  M-x writing-habit opens it.

;;;###autoload
(defalias 'writing-habit #'writing-habit-dispatch
  "Open the writing-habit menu, one group per stage of the weekly loop.")


;;;; Command-line dispatch

(defconst writing-habit--flags '("--dry-run")
  "Options that take no value.")

(defun writing-habit--parse-args (args)
  "Split ARGS into a cons (POSITIONALS . OPTIONS).
POSITIONALS is a list of bare tokens.  OPTIONS is an alist mapping the name
of each --flag (without the dashes) to the token that follows it, or to t
for an option in `writing-habit--flags', which takes no value."
  (let ((pos '()) (opts '()))
    (while args
      (let ((tok (car args)))
        (cond
         ((member tok writing-habit--flags)
          (push (cons (substring tok 2) t) opts)
          (setq args (cdr args)))
         ((string-prefix-p "--" tok)
            (let ((key (substring tok 2))
                  (val (cadr args)))
              (when (or (null val) (string-prefix-p "--" val))
                (error "Option --%s needs a value" key))
              (push (cons key val) opts)
              (setq args (cddr args))))
         (t
          (push tok pos)
          (setq args (cdr args))))))
    (cons (nreverse pos) (nreverse opts))))

(defun writing-habit--opt (opts name)
  "Return the value of option NAME in OPTS, or nil."
  (cdr (assoc name opts)))

(defun writing-habit--req (opts name)
  "Return the value of option NAME in OPTS, or signal a usage error."
  (or (writing-habit--opt opts name)
      (error "Missing required option --%s" name)))

(defun writing-habit--run-name (pos opts)
  "Run the name command on POS and OPTS."
  (let ((code (nth 1 pos)))
    (unless code (error "Usage: name CODE [--table FILE]"))
    (writing-habit-name-report-string code (writing-habit--opt opts "table"))))

(defun writing-habit--run-initdb (opts)
  "Run the initdb command on OPTS."
  (let* ((dbf (writing-habit--req opts "db"))
         (db (writing-habit-db-connect dbf)))
    (unwind-protect (progn (writing-habit-db-init db) (format "Initialized %s" dbf))
      (writing-habit-db-close db))))

(defun writing-habit--run-plan (pos opts)
  "Run the plan command on POS and OPTS."
  (unless (equal (nth 1 pos) "import")
    (error "Usage: plan import PATH --week WEEK --db DB"))
  (let ((path (nth 2 pos))
        (week (writing-habit--req opts "week"))
        (db (writing-habit-db-connect (writing-habit--req opts "db"))))
    (unless path (error "Usage: plan import PATH --week WEEK --db DB"))
    (unwind-protect
        (format "Imported %d planned blocks from %s"
                (writing-habit-plan-import db path week) path)
      (writing-habit-db-close db))))

(defun writing-habit--run-track-import (pos opts)
  "Run track import on POS and OPTS."
  (let ((path (nth 2 pos))
        (fmt (or (writing-habit--opt opts "format") "csv"))
        (db (writing-habit-db-connect (writing-habit--req opts "db"))))
    (unless path (error "Usage: track import PATH [--format csv|ics] --db DB"))
    (unwind-protect
        (format "Imported %d sessions from %s"
                (pcase fmt
                  ("csv" (writing-habit-track-import-csv db path))
                  ("ics" (writing-habit-track-import-ics db path))
                  (_ (error "Unknown format %s, use csv or ics" fmt)))
                path)
      (writing-habit-db-close db))))

(defun writing-habit--run-track-add (opts)
  "Run track add on OPTS."
  (let ((db (writing-habit-db-connect (writing-habit--req opts "db")))
        (min (writing-habit--opt opts "minutes")))
    (unwind-protect
        (format "Added session %s"
                (writing-habit-track-add
                 db
                 :day (writing-habit--req opts "day")
                 :project (writing-habit--req opts "project")
                 :minutes (and min (string-to-number min))
                 :category (writing-habit--opt opts "category")
                 :start (writing-habit--opt opts "start")
                 :end (writing-habit--opt opts "end")
                 :note (writing-habit--opt opts "note")))
      (writing-habit-db-close db))))

(defun writing-habit--run-track-sync (pos opts)
  "Run track sync on POS and OPTS."
  (let ((source (nth 2 pos))
        (db (writing-habit-db-connect (writing-habit--req opts "db"))))
    (unless source
      (error "Usage: track sync MYTIME.DB --db DB [--since DAY] [--until DAY] %s"
             (concat "[--scope semester|legend|all] [--table FILE]"
                     " [--prospect-range RANGES|none] [--dry-run]")))
    (unwind-protect
        (let* ((since (or (writing-habit--opt opts "since")
                          (writing-habit-track-default-since db)))
               (until (writing-habit--opt opts "until"))
               (dry (writing-habit--opt opts "dry-run"))
               (ranges (writing-habit--opt opts "prospect-range"))
               (report (writing-habit-track-sync-mytime
                        db source :since since :until until
                        :scope (or (writing-habit--opt opts "scope") "semester")
                        :table (writing-habit--opt opts "table")
                        :dry-run dry
                        :prospect-ranges
                        (cond ((not (stringp ranges))
                               writing-habit-track-prospect-ranges)
                              ((member (downcase (string-trim ranges))
                                       '("" "none" "off"))
                               "")
                              (t ranges)))))
          (writing-habit-track-sync-report-string report source since until dry))
      (writing-habit-db-close db))))

(defun writing-habit--run-compare (opts)
  "Run the compare command on OPTS."
  (let* ((week (writing-habit--req opts "week"))
         (plot (writing-habit--opt opts "plot"))
         (db (writing-habit-db-connect (writing-habit--req opts "db"))))
    (unwind-protect
        (let ((out (writing-habit-report-week-string db week plot)))
          (if plot
              (progn (writing-habit-report-write-plot db week plot)
                     (concat out (format "\n# Wrote plot to %s\n" plot)))
            out))
      (writing-habit-db-close db))))

(defun writing-habit--run-dashboard (opts)
  "Run the dashboard command on OPTS."
  (let ((week (writing-habit--req opts "week"))
        (out (writing-habit--req opts "out"))
        (db (writing-habit-db-connect (writing-habit--req opts "db"))))
    (unwind-protect
        (progn (writing-habit-dashboard-write db week out)
               (format "Wrote dashboard to %s" out))
      (writing-habit-db-close db))))

(defun writing-habit--run-history (opts)
  "Run the history command on OPTS."
  (let ((start (writing-habit--opt opts "from"))
        (end (writing-habit--opt opts "to"))
        (plot (writing-habit--opt opts "plot"))
        (db (writing-habit-db-connect (writing-habit--req opts "db"))))
    (unwind-protect
        (let ((out (writing-habit-history-string db start end)))
          (if plot
              (progn (writing-habit-history-write-plots db plot start end)
                     (concat out (format "\n\nWrote plots to %s" plot)))
            out))
      (writing-habit-db-close db))))

(defun writing-habit--run-seasons (opts)
  "Run the seasons command on OPTS."
  (let ((out (writing-habit--req opts "out"))
        (db (writing-habit-db-connect (writing-habit--req opts "db"))))
    (unwind-protect
        (progn (writing-habit-seasons-write db out)
               (format "Wrote seasons dashboard to %s" out))
      (writing-habit-db-close db))))

(defun writing-habit--run-context (pos opts)
  "Run the context command on POS and OPTS."
  (let ((db (writing-habit-db-connect (writing-habit--req opts "db"))))
    (unwind-protect
        (pcase (nth 1 pos)
          ("set"
           (writing-habit-context-set
            db (writing-habit--req opts "week") (writing-habit--req opts "tag")
            (writing-habit--opt opts "note"))
           (format "Tagged the week of %s with %s"
                   (writing-habit--req opts "week") (writing-habit--req opts "tag")))
          ("clear"
           (format "Cleared %d tag(s) from the week of %s"
                   (writing-habit-context-clear
                    db (writing-habit--req opts "week") (writing-habit--opt opts "tag"))
                   (writing-habit--req opts "week")))
          ("list"
           (mapconcat
            (lambda (r)
              (format "%s  %s%s" (nth 0 r) (nth 1 r)
                      (if (nth 2 r) (concat "  " (nth 2 r)) "")))
            (writing-habit-context-list db (writing-habit--opt opts "week"))
            "\n"))
          (_ (error "Usage: context set|clear|list ...")))
      (writing-habit-db-close db))))

(defun writing-habit--dispatch (args)
  "Run the command described by ARGS and return its output string.
Signal an error on a usage problem.  This is the shared core of the batch
entry point, factored out so it can be tested directly."
  (let* ((parsed (writing-habit--parse-args args))
         (pos (car parsed))
         (opts (cdr parsed))
         (cmd (car pos)))
    (pcase cmd
      ("name" (writing-habit--run-name pos opts))
      ("initdb" (writing-habit--run-initdb opts))
      ("plan" (writing-habit--run-plan pos opts))
      ("track"
       (pcase (nth 1 pos)
         ("import" (writing-habit--run-track-import pos opts))
         ("add" (writing-habit--run-track-add opts))
         ("sync" (writing-habit--run-track-sync pos opts))
         (_ (error "Usage: track import|add|sync ..."))))
      ("compare" (writing-habit--run-compare opts))
      ("dashboard" (writing-habit--run-dashboard opts))
      ("history" (writing-habit--run-history opts))
      ("seasons" (writing-habit--run-seasons opts))
      ("context" (writing-habit--run-context pos opts))
      (_ (error (concat "Unknown command %S; use initdb, plan, track, compare, "
                      "dashboard, history, seasons, context, or name")
               (or cmd ""))))))

;;;###autoload
(defun writing-habit-batch ()
  "Entry point for command-line use through \"emacs --batch\".
Read the remaining command-line arguments, run the command, print the
result to standard output, and exit with a status code."
  (let ((args command-line-args-left))
    (setq command-line-args-left nil)
    (condition-case err
        (progn
          (princ (writing-habit--dispatch args))
          (princ "\n")
          (kill-emacs 0))
      (error
       (message "error: %s" (error-message-string err))
       (kill-emacs 1)))))

(provide 'writing-habit)
;;; writing-habit.el ends here
