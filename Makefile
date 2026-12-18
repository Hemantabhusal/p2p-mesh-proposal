export PATH := $(HOME)/Library/TinyTeX/bin/universal-darwin:/Library/TeX/texbin:$(PATH)
TEX := pdflatex
BIB := bibtex
TARGET := main
BUILD_DIR := build
DIST_DIR := dist
PDF_NAME := mesh-midterm-report.pdf

SOURCES := $(TARGET).tex vars.tex references.bib thapathaliece.cls \
	$(wildcard src/frontmatter/*.tex) \
	$(wildcard src/chapters/*.tex) \
	$(wildcard assets/diagrams/*) \
	$(wildcard assets/images/*) \
	$(wildcard assets/logos/*)

.PHONY: all clean

all: $(DIST_DIR)/$(PDF_NAME)

$(DIST_DIR)/$(PDF_NAME): $(SOURCES)
	mkdir -p $(BUILD_DIR) $(DIST_DIR)
	$(TEX) -interaction=nonstopmode -halt-on-error -output-directory=$(BUILD_DIR) $(TARGET).tex > $(BUILD_DIR)/pdflatex-1.log || (tail -80 $(BUILD_DIR)/pdflatex-1.log; false)
	$(BIB) $(BUILD_DIR)/$(TARGET) > $(BUILD_DIR)/bibtex.log || (tail -80 $(BUILD_DIR)/bibtex.log; false)
	$(TEX) -interaction=nonstopmode -halt-on-error -output-directory=$(BUILD_DIR) $(TARGET).tex > $(BUILD_DIR)/pdflatex-2.log || (tail -80 $(BUILD_DIR)/pdflatex-2.log; false)
	$(TEX) -interaction=nonstopmode -halt-on-error -output-directory=$(BUILD_DIR) $(TARGET).tex > $(BUILD_DIR)/pdflatex-3.log || (tail -80 $(BUILD_DIR)/pdflatex-3.log; false)
	if grep -q "Rerun to get cross-references right" $(BUILD_DIR)/pdflatex-3.log; then \
		$(TEX) -interaction=nonstopmode -halt-on-error -output-directory=$(BUILD_DIR) $(TARGET).tex > $(BUILD_DIR)/pdflatex-4.log || (tail -80 $(BUILD_DIR)/pdflatex-4.log; false); \
	fi
	cp $(BUILD_DIR)/$(TARGET).pdf $(DIST_DIR)/$(PDF_NAME)

clean:
	rm -rf $(BUILD_DIR)/* $(DIST_DIR)/*
