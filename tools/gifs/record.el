;;; record.el --- Record the README GIFs from a GUI Emacs  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Blaine Mooers

;;; Commentary:

;; This file drives a GUI Emacs through three scripted scenes and takes a
;; screenshot after each step.  tools/gifs/assemble.py turns the screenshots
;; into the GIFs that the README shows.  Run it from the repository root:
;;
;;   make gifs
;;
;; or one scene at a time:
;;
;;   emacs -Q -l tools/gifs/record.el --eval '(wh-rec-run "table")'
;;
;; The scenes are `table', `menu', and `views'.
;;
;; Emacs starts with -Q, so your own configuration, key bindings, and buffers
;; stay out of the frames.  The scenes work on a demo week that this file
;; writes to `wh-rec-demo-dir', dated in the current week, so the scenes run
;; in any week.  Nothing outside that folder is written: the Pomodoro record,
;; the Pomodoro state file, the transient history, and the mytime.db path all
;; point into it.
;;
;; The keys are real key presses.  A timer puts each key on
;; `unread-command-events', and the command loop reads it as if you had typed
;; it, so the minibuffer, the transient menus, and the idle timers of the
;; table mode all behave as they do by hand.
;;
;; On macOS the screenshots come from the screencapture command, which needs
;; the Screen Recording permission for the program that started Emacs
;; (Terminal, iTerm, or Emacs itself).  Keep the frame on the main display
;; with nothing on top of it while a scene runs.  On a Cairo build under X,
;; the frames come from `x-export-frames' and need no permission.
;;
;; Environment variables:
;;   WRITING_SCHEDULE_DIR  checkout of writing-schedule (default ../writing-schedule)
;;   WH_GIF_FONT           font of the frame, such as "Menlo-14"
;;   WH_GIF_THEME          theme to load (default modus-operandi)
;;   WH_GIF_DIR            demo and frames folder (default /tmp/wh-demo)

;;; Code:

(require 'cl-lib)

(defvar wh-rec-root
  (expand-file-name "../../" (file-name-directory (or load-file-name buffer-file-name)))
  "The root of the writing-habit-el checkout.")

(defvar wh-rec-demo-dir
  (file-name-as-directory
   (let ((dir (getenv "WH_GIF_DIR")))
     (if (and dir (not (string= dir ""))) dir "/tmp/wh-demo")))
  "The folder that holds the demo week and the captured frames.")

(defvar wh-rec-week-file "4gAeAsB-gWW.org"
  "The file name of the demo week, a schedule code.")

(defvar wh-rec--steps nil "The steps still to run.")
(defvar wh-rec--caption "" "The caption of the frames being captured.")
(defvar wh-rec--count 0 "The number of frames captured.")
(defvar wh-rec--frames-dir nil "The folder of the scene's frames.")
(defvar wh-rec--scene nil "The name of the scene being recorded.")

;;;; Setup

(defun wh-rec--date (days)
  "Return the date DAYS after today as YYYY-MM-DD."
  (format-time-string "%Y-%m-%d" (time-add (current-time) (days-to-time days))))

(defun wh-rec--monday ()
  "Return the time of the Monday on or before today."
  (let ((dow (string-to-number (format-time-string "%u"))))
    (time-subtract (current-time) (days-to-time (1- dow)))))

(defun wh-rec--weekday (offset)
  "Return the date OFFSET days after this week's Monday as YYYY-MM-DD."
  (format-time-string "%Y-%m-%d" (time-add (wh-rec--monday) (days-to-time offset))))

(defun wh-rec--write-demo ()
  "Write the demo week and its sessions into `wh-rec-demo-dir'.
The dates fall in the current week, so the forms of the menu, which
start at today, find the data."
  (make-directory wh-rec-demo-dir t)
  (dolist (f (directory-files wh-rec-demo-dir t "\\`[^.]"))
    (unless (file-directory-p f) (delete-file f)))
  (with-temp-file (expand-file-name wh-rec-week-file wh-rec-demo-dir)
    (insert (format "#+TITLE: Writing schedule for the week of %s

| Time <l>    | M | Tu | W | Th | F |
|-------------+---+----+---+----+---|
| Generative: |   |    |   |    |   |
| 07:00-08:30 | A | A  | A | A  | W |
| 08:45-10:15 |   |    |   |    | W |
| Rewriting:  |   |    |   |    |   |
| 10:30-12:00 | A | A  | A | A  |   |
| Supporting: |   |    |   |    |   |
| 13:00-14:30 | B | B  | B | B  |   |
|-------------+---+----+---+----+---|
| A: 1006AIrxOpt %s :safe:  |   |    |   |    |   |
| B: 0201dusp1 %s :safe:    |   |    |   |    |   |
| W: 0374qflip %s :risky:   |   |    |   |    |   |

#+NAME: progress
| Project ID | Project name | Est. hours | Hours spent | Weight | Deadline   | Days to deadline | Next week |
|------------+--------------+------------+-------------+--------+------------+------------------+-----------|
| 1006       | AIrxOpt      |         60 |        48.5 |    0.9 | %s |                9 | yes       |
| 0201       | dusp1        |         80 |        31.0 |    0.6 | %s |               34 | yes       |
| 0374       | qflip        |         40 |         6.5 |    0.3 | %s |               57 | yes       |
"
                    (format-time-string "%B %-d" (wh-rec--monday))
                    (wh-rec--date 9) (wh-rec--date 34) (wh-rec--date 57)
                    (wh-rec--date 9) (wh-rec--date 34) (wh-rec--date 57))))
  (with-temp-file (expand-file-name "actuals.csv" wh-rec-demo-dir)
    (insert "date,start,end,minutes,project_code,category,note\n")
    (dolist (row '((0 "07:05" "08:30" "" "A" "generative" "methods draft")
                   (0 "10:30" "12:00" "" "A" "editing" "rewrite results")
                   (0 "13:00" "14:15" "" "B" "support" "literature notes")
                   (1 "07:00" "08:30" "" "A" "generative" "discussion draft")
                   (1 "10:40" "11:30" "" "A" "editing" "cut short by a meeting")
                   (1 "13:00" "14:30" "" "B" "support" "reference checks")
                   (2 "07:00" "08:15" "" "A" "generative" "introduction")
                   (3 "07:00" "08:30" "" "A" "generative" "results draft")
                   (3 "10:30" "12:00" "" "A" "editing" "tighten abstract")
                   (3 "" "" "40" "B" "support" "figure captions")
                   (4 "07:10" "08:30" "" "W" "generative" "first sketch of the idea")))
      (insert (wh-rec--weekday (car row)) ","
              (mapconcat #'identity (cdr row) ",") "\n"))))

(defun wh-rec--schedule-dir ()
  "Return the folder of writing-schedule.el."
  (let ((dir (getenv "WRITING_SCHEDULE_DIR")))
    (if (and dir (not (string= dir "")))
        dir
      (expand-file-name "../writing-schedule" wh-rec-root))))

(defun wh-rec--batch (&rest args)
  "Run the writing-habit batch command with ARGS in a second Emacs."
  (let ((sched (wh-rec--schedule-dir)))
    (apply #'call-process (expand-file-name invocation-name invocation-directory)
           nil nil nil "--batch" "-Q" "-L" wh-rec-root "-L" sched
           "-l" "writing-habit" "-f" "writing-habit-batch" args)))

(defun wh-rec--seed-plan ()
  "Create the demo database and import the demo week as its plan."
  (let ((db (expand-file-name "habit.db" wh-rec-demo-dir)))
    (wh-rec--batch "initdb" "--db" db)
    (wh-rec--batch "plan" "import" (expand-file-name wh-rec-week-file wh-rec-demo-dir)
                   "--week" (wh-rec--weekday 0) "--db" db)))

(defun wh-rec--setup (cols rows)
  "Prepare Emacs and a frame of COLS by ROWS for recording."
  (setq inhibit-startup-screen t
        make-backup-files nil
        auto-save-default nil
        create-lockfiles nil
        ring-bell-function #'ignore
        use-short-answers t
        use-dialog-box nil
        use-file-dialog nil
        suggest-key-bindings nil
        extended-command-suggest-shorter nil
        org-startup-folded nil
        ;; Keep every file the session could write inside the demo folder.
        user-emacs-directory wh-rec-demo-dir)
  (when (fboundp 'tool-bar-mode) (tool-bar-mode -1))
  (when (fboundp 'scroll-bar-mode) (scroll-bar-mode -1))
  (unless (eq system-type 'darwin) (menu-bar-mode -1))
  (blink-cursor-mode -1)
  (add-to-list 'load-path wh-rec-root)
  (add-to-list 'load-path (wh-rec--schedule-dir))
  (load-theme (intern (or (getenv "WH_GIF_THEME") "modus-operandi")) t)
  (when (getenv "WH_GIF_FONT") (set-frame-font (getenv "WH_GIF_FONT") t t))
  (require 'writing-habit)
  (require 'writing-habit-pomodoro)
  (require 'transient)
  (setq writing-habit-default-db (expand-file-name "habit.db" wh-rec-demo-dir)
        writing-habit-track-mytime-db (expand-file-name "mytime.db" wh-rec-demo-dir)
        writing-habit-pomodoro-record-db nil
        writing-habit-pomodoro-db-dir wh-rec-demo-dir
        writing-habit-pomodoro-state-file (expand-file-name "pomodoro.eld" wh-rec-demo-dir)
        writing-habit-pomodoro-tick nil
        writing-habit-pomodoro-buzzer nil
        writing-habit-menu-text-scale 1.0
        transient-save-history nil
        transient-history-file (expand-file-name "transient-history.el" wh-rec-demo-dir))
  (set-frame-size nil cols rows)
  (set-frame-position nil 60 60)
  (raise-frame)
  (select-frame-set-input-focus (selected-frame)))

;;;; Capturing a frame

(defun wh-rec--capture (file)
  "Write a screenshot of the selected frame to FILE, a PNG."
  (redisplay t)
  (cond
   ((eq system-type 'darwin)
    (pcase-let ((`(,left ,top ,right ,bottom) (frame-edges nil 'outer-edges)))
      (let ((status (call-process "screencapture" nil nil nil "-x" "-o" "-t" "png"
                                  "-R" (format "%d,%d,%d,%d" left top
                                               (- right left) (- bottom top))
                                  file)))
        (unless (and (eq status 0) (file-exists-p file))
          (error "The screencapture command failed (status %s).  Grant Screen \
Recording to the program that started Emacs" status)))))
   ((fboundp 'x-export-frames)
    (let ((coding-system-for-write 'binary))
      (write-region (x-export-frames nil 'png) nil file nil 'silent)))
   ((executable-find "import")
    (call-process "import" nil nil nil "-window"
                  (frame-parameter nil 'outer-window-id) file))
   (t (error "No way to take a screenshot on this system"))))

(defun wh-rec--snap (ms)
  "Capture one frame that the GIF shows for MS milliseconds."
  (setq wh-rec--count (1+ wh-rec--count))
  (let ((name (format "frame-%04d.png" wh-rec--count)))
    (wh-rec--capture (expand-file-name name wh-rec--frames-dir))
    (let ((coding-system-for-write 'utf-8))
      (write-region (format "%s\t%d\t%s\n" name ms wh-rec--caption) nil
                    (expand-file-name "frames.tsv" wh-rec--frames-dir) t 'silent))))

;;;; The step runner

(defun wh-rec--press (keys)
  "Put KEYS, in `kbd' notation, on the input queue."
  (setq unread-command-events
        (append unread-command-events (listify-key-sequence (kbd keys)))))

(defun wh-rec--expand (steps)
  "Expand the compound steps of STEPS into plain ones."
  (let (out)
    (dolist (s steps)
      (pcase s
        ;; (:repeat KEYS N MS) presses KEYS N times with a short frame each.
        (`(:repeat ,keys ,n ,ms)
         (dotimes (_ n) (push `(:keys ,keys 0.08) out) (push `(:snap ,ms) out)))
        ;; (:mx COMMAND HOLD) runs COMMAND through M-x and holds the result.
        (`(:mx ,command ,hold)
         (push '(:keys "M-x" 0.4) out) (push '(:snap 350) out)
         (let* ((n (max 1 (/ (length command) 3))) (i 0))
           (while (< i (length command))
             (push `(:text ,(substring command i (min (length command) (+ i n))) 0.12) out)
             (push '(:snap 140) out)
             (setq i (+ i n))))
         (push '(:snap 450) out) (push '(:keys "RET" 1.5) out) (push `(:snap ,hold) out))
        (_ (push s out))))
    (nreverse out)))

(defun wh-rec--fail (err)
  "Record ERR and leave Emacs with a failing status."
  (write-region (format "%s: %S\n" wh-rec--scene err) nil
                (expand-file-name "error.log" wh-rec--frames-dir) t 'silent)
  (kill-emacs 1))

(defun wh-rec--next ()
  "Run the next step, then schedule the one after it."
  (condition-case err
      (let ((step (pop wh-rec--steps)) (delay 0.05))
        (pcase step
          ('nil (kill-emacs 0))
          (`(:caption ,text) (setq wh-rec--caption text))
          (`(:keys ,keys) (wh-rec--press keys) (setq delay 0.6))
          (`(:keys ,keys ,wait) (wh-rec--press keys) (setq delay wait))
          (`(:text ,text ,wait)
           (setq unread-command-events
                 (append unread-command-events (string-to-list text))
                 delay wait))
          (`(:snap ,ms) (wh-rec--snap ms))
          (`(:wait ,secs) (setq delay secs))
          (`(:eval ,form) (eval form t))
          (_ (error "Unknown step %S" step)))
        (run-at-time delay nil #'wh-rec--next))
    (error (wh-rec--fail err))))

;;;; The scenes

(defun wh-rec--scene-table ()
  "The table mode: tints, echo area, insert, completion, clash, report, move."
  '((:caption "A file named with a schedule code opens in writing-habit-table-mode, tinted by activity")
    (:wait 1.0) (:snap 3000)
    (:caption "The echo area names the project, deadline, risk, and activity of the code at point")
    (:repeat "<down>" 5 110) (:keys "C-a" 0.1) (:repeat "<right>" 16 40) (:wait 1.3) (:snap 3200)
    (:caption "In the Time column, the blocks that do not overlap this one turn yellow")
    (:repeat "<left>" 12 40) (:wait 1.3) (:snap 3200)
    (:caption "Insert a block below (b in the C-c C-; menu). The prompt suggests a time range")
    (:keys "M-x" 0.4) (:snap 350)
    (:text "writing-habit-" 0.12) (:snap 140) (:text "table-insert-" 0.12) (:snap 140)
    (:text "below" 0.12) (:snap 400)
    (:keys "RET" 1.2) (:snap 2600) (:keys "RET" 1.5) (:snap 2200)
    (:caption "M-TAB completes a project code from the legend")
    (:keys "C-a" 0.1) (:repeat "<right>" 34 25) (:keys "C-M-i" 1.2) (:snap 2800)
    (:keys "C-g" 0.4)
    (:caption "Blocks that overlap on the same day turn red, and the mode line counts the clashes")
    (:keys "W" 1.6) (:snap 3500)
    (:caption "The week report gives the name, clashes, totals, and legend (r in the menu)")
    (:mx "writing-habit-table-report" 4000)
    (:keys "C-x 1" 0.6)
    (:caption "Clear the cell and the clash is gone")
    (:keys "DEL" 1.6) (:snap 2400)
    (:caption "M-<down> moves the block. Each move swaps two lines of the file")
    (:keys "M-<down>" 1.3) (:snap 1800)
    (:caption "A block can cross into the next section, which sets the activity it counts toward")
    (:keys "M-<down>" 1.3) (:snap 4000)))

(defun wh-rec--scene-menu ()
  "The command menu: the Track form, the log, and the Compare report."
  (let ((open '((:keys "M-x" 0.3) (:snap 300) (:text "writing-habit" 0.2) (:snap 450)
                (:keys "RET" 1.3))))
    `((:eval (wh-rec--seed-plan))
      (:caption "M-x writing-habit opens one menu for the whole weekly loop")
      (:wait 1.0) (:snap 1500) ,@open (:snap 4000)
      (:caption "t opens the Track form. Its options mirror the command line")
      (:keys "t" 1.0) (:snap 3200)
      (:caption "-f chooses the CSV of the sessions you actually wrote")
      (:keys "-" 0.2) (:keys "f" 1.0) (:snap 900) (:text "act" 0.2) (:snap 300) (:keys "TAB" 0.5) (:snap 1200)
      (:keys "RET" 1.0) (:snap 2200)
      (:caption "i imports it. The log shows the equivalent shell lines, then the output")
      (:keys "i" 2.0) (:snap 4500)
      (:caption "Back in the menu, c opens the Compare form, seeded with the same database and week")
      ,@open (:snap 1500) (:keys "c" 1.0) (:snap 3200)
      (:caption "c compares the week you planned with the week you had, as an org buffer")
      (:keys "c" 2.5) (:snap 3000)
      (:keys "C-x o" 0.4) (:keys "C-x 1" 0.8) (:snap 5500))))

(defun wh-rec--scene-views ()
  "The hour view, the progress dashboard, and the Pomodoro timer."
  '((:caption "Two dashboards of the open week, and a Pomodoro timer")
    (:wait 1.0) (:snap 1800)
    (:caption "The hour view has one row per hour and one column per day (h in the C-c C-; menu)")
    (:mx "writing-habit-hours" 4500)
    (:caption "RET on a block jumps to its cell in the table")
    (:repeat "<down>" 7 120) (:repeat "<right>" 23 40) (:snap 1500)
    (:keys "RET" 1.5) (:snap 3000)
    (:caption "The progress dashboard draws one bar per unfinished project (g in the menu)")
    (:mx "writing-habit-progress" 5500)
    (:keys "q" 0.8)
    (:caption "A Pomodoro timer for the block at point counts down in the mode line (j in the menu)")
    (:mx "writing-habit-pomodoro-start" 1000)
    (:wait 1.0) (:snap 1000) (:wait 1.0) (:snap 1000) (:wait 1.0) (:snap 1000)
    (:wait 1.0) (:snap 1000) (:wait 1.0) (:snap 3000)))

(defconst wh-rec-scenes
  '(("table" 112 22 wh-rec--scene-table)
    ("menu" 100 26 wh-rec--scene-menu)
    ("views" 100 30 wh-rec--scene-views))
  "Each scene: its name, the frame's columns and rows, and its step function.")

;;;###autoload
(defun wh-rec-run (scene)
  "Record SCENE, one of the names in `wh-rec-scenes', then leave Emacs."
  (pcase-let ((`(,name ,cols ,rows ,fn)
               (or (assoc scene wh-rec-scenes) (error "No scene named %s" scene))))
    (setq wh-rec--scene name
          wh-rec--frames-dir (file-name-as-directory
                              (expand-file-name (concat "frames/" name) wh-rec-demo-dir))
          wh-rec--count 0
          wh-rec--caption "")
    (wh-rec--write-demo)
    (when (file-directory-p wh-rec--frames-dir)
      (dolist (f (directory-files wh-rec--frames-dir t "\\`[^.]")) (delete-file f)))
    (make-directory wh-rec--frames-dir t)
    (wh-rec--setup cols rows)
    (find-file (expand-file-name wh-rec-week-file wh-rec-demo-dir))
    (setq wh-rec--steps (wh-rec--expand (funcall fn)))
    (run-at-time 1.5 nil #'wh-rec--next)))

(provide 'record)
;;; record.el ends here
