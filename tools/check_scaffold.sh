#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

required_files=(
  main.tex
  vars.tex
  references.bib
  Makefile
  thapathaliece.cls
  assets/logos/logo.png
  src/frontmatter/cover.tex
  src/frontmatter/abstract.tex
  src/frontmatter/acknowledgement.tex
  src/frontmatter/toc.tex
  src/frontmatter/abbreviations.tex
  src/chapters/01_introduction.tex
  src/chapters/02_literature_review.tex
  src/chapters/03_system_requirements.tex
  src/chapters/04_system_architecture_working_principle.tex
  src/chapters/05_protocol_packet_design.tex
  src/chapters/06_expected_result_outcome.tex
  src/chapters/07_project_management.tex
  src/chapters/08_limitations_future_enhancements.tex
  src/chapters/09_conclusion.tex
)

for path in "${required_files[@]}"; do
  if [[ ! -f "$path" ]]; then
    echo "missing required file: $path" >&2
    exit 1
  fi
done

grep -Fq "\\documentclass[12pt]{thapathaliece}" main.tex
grep -Fq "TEX := pdflatex" Makefile
grep -Fq "\\input{vars.tex}" main.tex
grep -Fq "\\input{src/frontmatter/toc}" main.tex
grep -Fq "\\pagenumbering{roman}" main.tex
grep -Fq "\\pagenumbering{arabic}" main.tex
grep -Fq "\\bibliographystyle{IEEEtran}" main.tex
grep -Fq "Dr. Binod Sapkota" vars.tex
grep -Fq "assets/logos/logo.png" src/frontmatter/cover.tex
grep -Fq "\\listoffigures" src/frontmatter/toc.tex
grep -Fq "\\listoftables" src/frontmatter/toc.tex
grep -Fq "LIST OF ABBREVIATIONS" src/frontmatter/toc.tex
grep -Fq "\\chapter{INTRODUCTION}" src/chapters/01_introduction.tex
grep -Fq "\\chapter{LITERATURE REVIEW}" src/chapters/02_literature_review.tex
grep -Fq "\\chapter{SYSTEM REQUIREMENTS}" src/chapters/03_system_requirements.tex
grep -Fq "\\chapter{SYSTEM ARCHITECTURE AND WORKING PRINCIPLE}" src/chapters/04_system_architecture_working_principle.tex
grep -Fq "\\chapter{PROTOCOL AND PACKET DESIGN}" src/chapters/05_protocol_packet_design.tex
grep -Fq "\\chapter{EXPECTED RESULT AND OUTCOME}" src/chapters/06_expected_result_outcome.tex
grep -Fq "\\chapter{PROJECT MANAGEMENT}" src/chapters/07_project_management.tex
grep -Fq "\\chapter{LIMITATIONS AND FUTURE ENHANCEMENTS}" src/chapters/08_limitations_future_enhancements.tex
grep -Fq "\\chapter{CONCLUSION}" src/chapters/09_conclusion.tex

ack_line="$(grep -n "\\\\input{src/frontmatter/acknowledgement}" main.tex | cut -d: -f1)"
abstract_line="$(grep -n "\\\\input{src/frontmatter/abstract}" main.tex | cut -d: -f1)"
if (( ack_line >= abstract_line )); then
  echo "acknowledgement must appear before abstract" >&2
  exit 1
fi

if [[ -e metadata.tex || -d config || -d frontmatter || -d chapters ]]; then
  echo "old article-based scaffold files are still present" >&2
  exit 1
fi

if grep -REiq "semi-final defense|final defense|Second Defense|Current Development Plan|development progress|progress report" main.tex vars.tex src; then
  echo "formal proposal contains forbidden defense/progress wording" >&2
  exit 1
fi

if grep -REq "List of Algorithms|LIST OF ALGORITHMS|LIST OF SYMBOLS|listofalgorithms" main.tex src; then
  echo "active front matter must not include algorithm or symbol lists" >&2
  exit 1
fi

if grep -REiq "senior|previous wireless relay|Operational Feasibility|Economic Feasibility|Schedule Feasibility|Documentation Outcome|Defense Outcome" src; then
  echo "old proposal content is still present" >&2
  exit 1
fi

if [[ -f dist/mesh-proposal.pdf ]]; then
  pages="$(pdfinfo dist/mesh-proposal.pdf | awk '/^Pages:/ {print $2}')"
  if (( pages > 30 )); then
    echo "scaffold PDF is unexpectedly long: $pages pages" >&2
    exit 1
  fi

  all_text="$(pdftotext dist/mesh-proposal.pdf -)"
  grep -Fq "TABLE OF CONTENTS" <<<"$all_text"
  grep -Fq "SYSTEM ARCHITECTURE AND WORKING PRINCIPLE" <<<"$all_text"
  grep -Fq "PROTOCOL AND PACKET DESIGN" <<<"$all_text"
  grep -Fq "PROJECT MANAGEMENT" <<<"$all_text"

  if grep -Eiq "semi-final defense|final defense|Second Defense|Current Development Plan|development progress|progress report" <<<"$all_text"; then
    echo "PDF contains forbidden defense/progress wording" >&2
    exit 1
  fi
fi

echo "scaffold checks passed"
