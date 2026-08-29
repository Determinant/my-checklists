.PHONY: all clean FORCE
.INTERMEDIATE: %-print.tex checklist-build.tex planning.tex

#.PRECIOUS: da40.tex

all: c172s.pdf maneuver.pdf da40.pdf planning.pdf all-print.pdf c172s-print.pdf da40-print.pdf
clean:
	rm -f *.pdf *.aux *.log

xwind.tex:

RST2LATEX_STYLE = ./clipboard-v3.tex
CHECKLIST_FONTS = fonts/b612/B612-Regular.ttf fonts/b612/B612-Italic.ttf \
	fonts/b612/B612-Bold.ttf fonts/b612/B612-BoldItalic.ttf
CHECKLIST_AUTHOR := Ted Yin
BUILD_DATE := $(shell LC_ALL=C date '+%d %b %Y' | tr '[:lower:]' '[:upper:]')
LATEX_FLAGS = -interaction=nonstopmode -halt-on-error

FORCE:

checklist-build.tex: Makefile FORCE
	printf '%s\n' '\renewcommand{\ChecklistMarginStamp}{($(CHECKLIST_AUTHOR) $(BUILD_DATE))}' > $@

%.tex: %.rst ./clipboard-v3.tex Makefile FORCE
	rst2latex --no-doc-title --documentclass article --documentoptions 10pt --stylesheet=$(RST2LATEX_STYLE) $< > $@
	sed -i '/^\\begin{document}.*/a \\\\begin{multicols*}{3}' $@
	sed -i '/^\\end{document}.*/i \\\\end{multicols*}' $@
	sed -i ':a;/\\item/s/\(.*\) - \(.*\)/\1{}\\mydotfill{}\2/g;ta' $@

planning.tex: planning.rst ./clipboard-v3.tex Makefile FORCE
	rst2latex --no-doc-title --documentclass article --documentoptions 10pt --stylesheet=$(RST2LATEX_STYLE) $< > $@
	sed -i '/^\\begin{document}.*/a \\\\begin{multicols*}{2}' $@
	sed -i '/^\\end{document}.*/i \\\\end{multicols*}' $@

%-print.pdf: %-print.tex
	pdflatex $(LATEX_FLAGS) $<
	pdflatex $(LATEX_FLAGS) $<

%.pdf: %.tex ./clipboard-v2.tex ./clipboard-v3.tex checklist-build.tex $(CHECKLIST_FONTS)
	lualatex $(LATEX_FLAGS) $<
	lualatex $(LATEX_FLAGS) $<
	lualatex $(LATEX_FLAGS) $<

%-print.tex: %.pdf Makefile
	@pages=$$(pdftk $< dump_data | awk '/^NumberOfPages:/ {print $$2}'); \
	{ \
		printf '%s\n' '\documentclass{article}'; \
		printf '%s\n' '\usepackage[paperwidth=11in,paperheight=8.5in,margin=0in]{geometry}'; \
		printf '%s\n' '\usepackage{graphicx}'; \
		printf '%s\n' '\pdfcatalog{/ViewerPreferences << /Duplex /DuplexFlipLongEdge >>}'; \
		printf '%s\n' '\pagestyle{empty}'; \
		printf '%s\n' '\setlength{\parindent}{0pt}'; \
		printf '%s\n' '\newcommand{\clipblank}{\makebox[5.5in][l]{\rule{0pt}{8.5in}}}'; \
		printf '%s\n' '\begin{document}'; \
		i=1; \
		while [ $$i -le $$pages ]; do \
			right_front=$$i; \
			right_back=$$((i + 1)); \
			left_front=$$((i + 2)); \
			left_back=$$((i + 3)); \
			printf '%s' '\noindent\hbox to \paperwidth{'; \
			if [ $$left_front -le $$pages ]; then printf '\\includegraphics[page=%s]{%s}' "$$left_front" '$<'; else printf '%s' '\clipblank'; fi; \
			if [ $$right_front -le $$pages ]; then printf '\\includegraphics[page=%s]{%s}' "$$right_front" '$<'; else printf '%s' '\clipblank'; fi; \
			printf '%s\n' '}\newpage'; \
			if [ $$left_back -le $$pages ] || [ $$right_back -le $$pages ]; then \
				printf '%s' '\noindent\hbox to \paperwidth{'; \
				if [ $$left_back -le $$pages ]; then printf '\\raisebox{8.5in}[8.5in][0pt]{\\includegraphics[page=%s,angle=180]{%s}}' "$$left_back" '$<'; else printf '%s' '\clipblank'; fi; \
				if [ $$right_back -le $$pages ]; then printf '\\raisebox{8.5in}[8.5in][0pt]{\\includegraphics[page=%s,angle=180]{%s}}' "$$right_back" '$<'; else printf '%s' '\clipblank'; fi; \
				printf '%s\n' '}\newpage'; \
			fi; \
			i=$$((i + 4)); \
		done; \
		printf '%s\n' '\end{document}'; \
	} > $@


all.pdf: da40.pdf planning.pdf c172s.pdf
	pdftk A=da40.pdf B=c172s.pdf C=planning.pdf cat A B C output $@
