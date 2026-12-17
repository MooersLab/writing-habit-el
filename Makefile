# Makefile for the writing-habit Emacs Lisp package.
#
#   make test      run the ERT suite in batch
#   make compile   byte-compile every module, treating warnings as failures
#   make clean     remove byte-compiled files
#   make gifs      record the README GIFs in a GUI Emacs (see tools/gifs/README.org)
#
# Most tests need writing-schedule.el.  The Makefile uses a checkout in
# ../writing-schedule when there is one.  Point WRITING_SCHEDULE_DIR at
# another checkout to use that one; without any, those tests skip themselves.
#
#   make test WRITING_SCHEDULE_DIR=/path/to/writing-schedule

EMACS ?= emacs
WRITING_SCHEDULE_DIR ?= $(wildcard ../writing-schedule)

MODULES = writing-habit-util.el \
          writing-habit-db.el \
          writing-habit-name.el \
          writing-habit-lists.el \
          writing-habit-columns.el \
          writing-habit-plan.el \
          writing-habit-track.el \
          writing-habit-compare.el \
          writing-habit-records.el \
          writing-habit-report.el \
          writing-habit-dashboard.el \
          writing-habit-context.el \
          writing-habit-seasons.el \
          writing-habit-history.el \
          writing-habit-table.el \
          writing-habit-table-auto.el \
          writing-habit-menu.el \
          writing-habit-table-mode.el \
          writing-habit-dispatch.el \
          writing-habit-coach.el \
          writing-habit-checks.el \
          writing-habit-helpers.el \
          writing-habit-progress.el \
          writing-habit-hours.el \
          writing-habit-insights.el \
          writing-habit-pomodoro.el \
          writing-habit-horizons.el \
          writing-habit-objectives.el \
          writing-habit.el

TESTS = test/writing-habit-util-tests.el \
        test/writing-habit-name-tests.el \
        test/writing-habit-lists-tests.el \
        test/writing-habit-columns-tests.el \
        test/writing-habit-db-tests.el \
        test/writing-habit-plan-tests.el \
        test/writing-habit-track-tests.el \
        test/writing-habit-compare-tests.el \
        test/writing-habit-dashboard-tests.el \
        test/writing-habit-main-tests.el \
        test/writing-habit-seasons-tests.el \
        test/writing-habit-history-tests.el \
        test/writing-habit-table-tests.el \
        test/writing-habit-table-mode-tests.el \
        test/writing-habit-dispatch-tests.el \
        test/writing-habit-coach-tests.el \
        test/writing-habit-checks-tests.el \
        test/writing-habit-helpers-tests.el \
        test/writing-habit-progress-tests.el \
        test/writing-habit-hours-tests.el \
        test/writing-habit-insights-tests.el \
        test/writing-habit-pomodoro-tests.el \
        test/writing-habit-menu-tests.el \
        test/writing-habit-prospecting-tests.el \
        test/writing-habit-horizons-tests.el \
        test/writing-habit-objectives-tests.el

LOADPATH = -L . $(if $(WRITING_SCHEDULE_DIR),-L $(WRITING_SCHEDULE_DIR),)
TESTLOAD = $(foreach t,$(TESTS),-l $(t))

.PHONY: test compile clean checkdoc lint parity gifs

test:
	$(EMACS) -Q -batch $(LOADPATH) -l ert $(TESTLOAD) \
	  -f ert-run-tests-batch-and-exit

compile:
	$(EMACS) -Q -batch $(LOADPATH) \
	  --eval "(setq byte-compile-error-on-warn t)" \
	  -f batch-byte-compile $(MODULES)

checkdoc:
	$(EMACS) -Q -batch $(LOADPATH) \
	  --eval "(require 'checkdoc)" \
	  --eval "(setq checkdoc-diagnostic-buffer \"*warn*\")" \
	  --eval "(dolist (f (list $(foreach m,$(MODULES),\"$(m)\"))) (checkdoc-file f))"

# package-lint comes from MELPA; install it once with M-x package-install.
lint:
	$(EMACS) -Q -batch $(LOADPATH) \
	  --eval "(progn (require 'package) (package-initialize) (require 'package-lint))" \
	  --eval "(setq package-lint-main-file \"writing-habit.el\")" \
	  -f package-lint-batch-and-exit $(MODULES)

# Compare the table model with the Python one over every shipped table.
PY_DIR ?= ../writing-habit
WSPY_DIR ?= ../writing-schedule-py
parity:
	test/parity/run.sh $(WRITING_SCHEDULE_DIR) $(PY_DIR) $(WSPY_DIR)

# Record the README GIFs.  GUI_EMACS must start a graphical Emacs and stay in
# the foreground until Emacs exits, so on macOS point it at the binary inside
# the application, not at a wrapper that calls open.
GUI_EMACS ?= $(EMACS)
PYTHON ?= python3
WH_GIF_DIR ?= /tmp/wh-demo
GIF_WIDTH ?= 1000
gifs:
	for s in table menu views; do \
	  WH_GIF_DIR=$(WH_GIF_DIR) WRITING_SCHEDULE_DIR=$(abspath $(WRITING_SCHEDULE_DIR)) \
	    $(GUI_EMACS) -Q -l tools/gifs/record.el --eval "(wh-rec-run \"$$s\")" || exit 1; \
	done
	$(PYTHON) tools/gifs/assemble.py --width $(GIF_WIDTH) $(WH_GIF_DIR)/frames/table assets/images/table-mode.gif
	$(PYTHON) tools/gifs/assemble.py --width $(GIF_WIDTH) $(WH_GIF_DIR)/frames/menu assets/images/menu.gif
	$(PYTHON) tools/gifs/assemble.py --width $(GIF_WIDTH) $(WH_GIF_DIR)/frames/views assets/images/views.gif

clean:
	rm -f *.elc test/*.elc
