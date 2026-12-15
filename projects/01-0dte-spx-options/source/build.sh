#!/bin/sh
# Builds the project brief PDF from brief.md. Needs pandoc and weasyprint.
set -e
cd "$(dirname "$0")"
pandoc brief.md -s --css style.css -o brief.html
weasyprint brief.html "../0DTE-SPX-Options-Project-Brief.pdf"
rm brief.html
