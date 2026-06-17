#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

required_files=(
  main.tex
  metadata.tex
  references.bib
  Makefile
  assets/logos/logo.png
  assets/diagrams/gantt_chart.png
  config/packages.tex
  config/formatting.tex
  config/commands.tex
  frontmatter/cover.tex
  frontmatter/abstract.tex
  frontmatter/acknowledgement.tex
  frontmatter/abbreviations.tex
  chapters/01_introduction.tex
  chapters/02_literature_review.tex
  chapters/03_system_design.tex
  chapters/04_methodology.tex
  chapters/05_expected_outcome.tex
  chapters/06_limitations_future_work.tex
  chapters/07_feasibility_study.tex
  chapters/08_project_timeline.tex
  chapters/09_project_budget.tex
)

for path in "${required_files[@]}"; do
  if [[ ! -f "$path" ]]; then
    echo "missing required file: $path" >&2
    exit 1
  fi
done

grep -Fq "\\documentclass[12pt,a4paper]{article}" main.tex
grep -Fq "\\usepackage[a4paper,left=1.5in,right=1in,top=1in,bottom=1in]{geometry}" config/packages.tex
grep -Fq "\\setmainfont{Times New Roman}" config/packages.tex
grep -Fq "\\usepackage{microtype}" config/packages.tex
grep -Fq "\\usepackage{tikz}" config/packages.tex
grep -Fq "\\onehalfspacing" config/formatting.tex
grep -Fq "\\justifying" config/formatting.tex
grep -Fq "\\setlength{\\parindent}{0pt}" config/formatting.tex
grep -Fq "\\setlength{\\parskip}{0pt}" config/formatting.tex
grep -Fq "\\pagenumbering{roman}" main.tex
grep -Fq "\\pagenumbering{arabic}" main.tex
grep -Fq "\\bibliographystyle{IEEEtran}" main.tex
grep -Fq "Dr. Binod Sapkota" metadata.tex
grep -Fq "\\newcommand{\\CollegeLogo}{assets/logos/logo.png}" metadata.tex
grep -Fq "assets/logos/logo.png" frontmatter/cover.tex
grep -Fq "FEASIBILITY STUDY" chapters/07_feasibility_study.tex
grep -Fq "PROJECT TIMELINE" chapters/08_project_timeline.tex
grep -Fq "ESTIMATED PROJECT BUDGET" chapters/09_project_budget.tex
grep -Fq "\\systemarchitecturediagram" chapters/03_system_design.tex
grep -Fq "\\routeRepairDiagram" chapters/03_system_design.tex
grep -Fq "\\offlineQueueDiagram" chapters/03_system_design.tex
grep -Fq "assets/diagrams/system_methodology_overview.png" chapters/04_methodology.tex
grep -Fq "Instrumentation Tools" chapters/04_methodology.tex
grep -Fq "\\textbf{Dr. Binod Sapkota}" frontmatter/acknowledgement.tex

if grep -Fq "ProjectSubtitle" frontmatter/cover.tex; then
  echo "cover must not include project subtitle" >&2
  exit 1
fi

if grep -Fq "SupervisorName" frontmatter/cover.tex; then
  echo "cover must not include supervisor name" >&2
  exit 1
fi

if grep -REiq "senior|A Telecommunication System Based on Wireless Relay Network|seniorWirelessRelay|previous wireless relay" chapters frontmatter references.bib; then
  echo "proposal must not include senior/previous-project context" >&2
  exit 1
fi

if grep -REiq "\\bphase\\b|\\bPhase\\b" chapters frontmatter; then
  echo "formal proposal must not mention phase-wise/internal planning language" >&2
  exit 1
fi

if grep -Eq "Operational Feasibility|Economic Feasibility|Schedule Feasibility" chapters/07_feasibility_study.tex; then
  echo "removed feasibility subsections are still present" >&2
  exit 1
fi

if grep -Eq "The proposed system is feasible as a final-year engineering prototype|The feasibility study focuses on the practical ability" chapters/07_feasibility_study.tex; then
  echo "removed feasibility paragraph is still present" >&2
  exit 1
fi

if grep -Eq "Documentation Outcome|Defense Outcome" chapters/05_expected_outcome.tex; then
  echo "removed expected-outcome subsections are still present" >&2
  exit 1
fi

if grep -Eq "The report should include|It needs to show that the project" chapters/05_expected_outcome.tex; then
  echo "evaluation outcome still uses informal report wording" >&2
  exit 1
fi

if grep -Eq "working prototype|production guarantees" chapters/04_methodology.tex; then
  echo "methodology evaluation still contains informal prototype-guarantee wording" >&2
  exit 1
fi

if grep -Eq "The project is intentionally scoped as a final-year prototype|Clear limitations make the proposal stronger" chapters/06_limitations_future_work.tex; then
  echo "removed limitations introduction is still present" >&2
  exit 1
fi

if grep -Eq "\\\\begin\\{tabular\\}|\\\\begin\\{tabularx\\}|\\\\textbf\\{Abbreviation\\}|Full Form" frontmatter/abbreviations.tex; then
  echo "abbreviations must be a clean list, not a table" >&2
  exit 1
fi

grep -Fq "text width=2.8cm" config/commands.tex

grep -Fq "Project Schedule Estimation (9-Month Timeline)" chapters/08_project_timeline.tex
grep -Fq "assets/diagrams/gantt_chart.png" chapters/08_project_timeline.tex
if grep -Eq "\\\\begin\\{tabular\\}|\\\\begin\\{tabularx\\}" chapters/08_project_timeline.tex; then
  echo "timeline must use gantt_chart.png instead of a table" >&2
  exit 1
fi
grep -Fq "Estimated Grand Total" chapters/09_project_budget.tex
grep -Fq "18,200" chapters/09_project_budget.tex
grep -Fq "espressifEsp32Datasheet" references.bib
grep -Fq "semtechSx1276Datasheet" references.bib
grep -Fq "rfc5116" references.bib

if [[ -f dist/mesh-proposal.pdf ]]; then
  pages="$(pdfinfo dist/mesh-proposal.pdf | awk '/^Pages:/ {print $2}')"
  if (( pages > 35 )); then
    echo "expected PDF page count not to exceed 35, got $pages" >&2
    exit 1
  fi

  first_page_text="$(pdftotext -f 1 -l 1 dist/mesh-proposal.pdf -)"
  if grep -Eq "Dr\\. Binod Sapkota|A Decentralized P2P LoRa Mesh Messaging Prototype" <<<"$first_page_text"; then
    echo "cover page still contains removed supervisor/subtitle text" >&2
    exit 1
  fi

  all_text="$(pdftotext dist/mesh-proposal.pdf -)"
  if grep -Eiq "senior|A Telecommunication System Based on Wireless Relay Network|previous wireless relay|Operational Feasibility|Economic Feasibility|Schedule Feasibility|Documentation Outcome|Defense Outcome|The project is intentionally scoped as a final-year prototype|The proposed system is feasible as a final-year engineering prototype" <<<"$all_text"; then
    echo "PDF still contains removed proposal content" >&2
    exit 1
  fi

  grep -Fq "PROJECT TIMELINE" <<<"$all_text"
  grep -Fq "ESTIMATED PROJECT BUDGET" <<<"$all_text"
  grep -Fq "Estimated Grand Total" <<<"$all_text"
fi

echo "scaffold checks passed"
