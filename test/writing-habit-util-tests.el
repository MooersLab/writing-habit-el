;;; writing-habit-util-tests.el --- Tests for the shared helpers -*- lexical-binding: t; -*-

;;; Commentary:

;; These pin the behavior of the helpers that the modules used to copy.

;;; Code:

(require 'ert)
(require 'writing-habit-util)

(ert-deftest writing-habit-util/dates ()
  (should (= (writing-habit-util-iso-to-day "2026-10-14") 739903))
  (should (equal (writing-habit-util-day-to-iso 739903) "2026-10-14"))
  (should (equal (writing-habit-util-day-to-iso
                  (1+ (writing-habit-util-iso-to-day "2024-02-28")))
                 "2024-02-29"))
  (should (equal (writing-habit-util-day-to-iso
                  (1+ (writing-habit-util-iso-to-day "2026-12-31")))
                 "2027-01-01"))
  (should (string-match-p "\\`[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}\\'"
                          (writing-habit-util-today))))

(ert-deftest writing-habit-util/clock-minute ()
  (should (= (writing-habit-util-clock-minute "05:45") 345))
  (should (= (writing-habit-util-clock-minute "5:05-07:15") 305))
  (should (= (writing-habit-util-clock-minute "00:00") 0))
  (should-not (writing-habit-util-clock-minute nil))
  (should-not (writing-habit-util-clock-minute "noon"))
  (should-not (writing-habit-util-clock-minute " 05:45")))

(ert-deftest writing-habit-util/hours-string ()
  (should (equal (writing-habit-util-hours-string 0) "0 min"))
  (should (equal (writing-habit-util-hours-string 45) "45 min"))
  (should (equal (writing-habit-util-hours-string 60) "1 h 00 min"))
  (should (equal (writing-habit-util-hours-string 450) "7 h 30 min")))

(ert-deftest writing-habit-util/ratio ()
  (should (equal (writing-habit-util-ratio 510 1200) "0.42"))
  (should (equal (writing-habit-util-ratio 90 60) "1.50"))
  (should (equal (writing-habit-util-ratio 0 60) "0.00"))
  (should (equal (writing-habit-util-ratio 30 0) "n/a"))
  (should (equal (writing-habit-util-ratio 30 nil) "n/a")))

(ert-deftest writing-habit-util/key< ()
  (should (writing-habit-util-key< '(1 "a") '(1 "b")))
  (should-not (writing-habit-util-key< '(1 "b") '(1 "a")))
  (should-not (writing-habit-util-key< '(1 "a") '(1 "a")))
  (should (writing-habit-util-key< '(1) '(2 "a")))
  (should (writing-habit-util-key< '(nil 5) '(t 1)))
  (should (writing-habit-util-key< '(1) '(1 t)))
  (should-not (writing-habit-util-key< '(1) '(1 nil)))
  (should (equal (sort (list '(2 "b") '(1 "z") '(2 "a")) #'writing-habit-util-key<)
                 '((1 "z") (2 "a") (2 "b")))))

(ert-deftest writing-habit-util/database ()
  (let ((db (sqlite-open)))
    (unwind-protect
        (progn
          (sqlite-execute db "CREATE TABLE plan (id INTEGER)")
          (sqlite-execute db "CREATE VIEW v_plan AS SELECT id FROM plan")
          (should (equal (sort (writing-habit-util-db-objects db) #'string<)
                         '("plan" "v_plan")))
          (should (writing-habit-util-table-p db "plan"))
          (should-not (writing-habit-util-table-p db "v_plan"))
          (should-not (writing-habit-util-table-p db "missing")))
      (sqlite-close db))))

(ert-deftest writing-habit-util/db-path ()
  (defvar writing-habit-dispatch--last-db)
  (defvar writing-habit-default-db)
  (let ((writing-habit-dispatch--last-db "/tmp/last.db")
        (writing-habit-default-db "/tmp/default.db"))
    (should (equal (writing-habit-util-db-path) "/tmp/last.db")))
  (let ((writing-habit-dispatch--last-db nil)
        (writing-habit-default-db "/tmp/default.db"))
    (should (equal (writing-habit-util-db-path) "/tmp/default.db"))))

(provide 'writing-habit-util-tests)
;;; writing-habit-util-tests.el ends here
