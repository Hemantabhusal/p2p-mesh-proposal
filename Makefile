TEX := xelatex
BIB := bibtex
TARGET := main
BUILD_DIR := build
DIST_DIR := dist
PDF_NAME := mesh-proposal.pdf

SOURCES := $(TARGET).tex metadata.tex references.bib \
	$(wildcard config/*.tex) \
	$(wildcard frontmatter/*.tex) \
	$(wildcard chapters/*.tex)

.PHONY: all clean

all: $(DIST_DIR)/$(PDF_NAME)

$(DIST_DIR)/$(PDF_NAME): $(SOURCES)
	mkdir -p $(BUILD_DIR) $(DIST_DIR)
	$(TEX) -interaction=nonstopmode -halt-on-error -output-directory=$(BUILD_DIR) $(TARGET).tex
	$(BIB) $(BUILD_DIR)/$(TARGET)
	$(TEX) -interaction=nonstopmode -halt-on-error -output-directory=$(BUILD_DIR) $(TARGET).tex
	$(TEX) -interaction=nonstopmode -halt-on-error -output-directory=$(BUILD_DIR) $(TARGET).tex
	cp $(BUILD_DIR)/$(TARGET).pdf $(DIST_DIR)/$(PDF_NAME)

clean:
	rm -rf $(BUILD_DIR)/* $(DIST_DIR)/*
