set -eu
cd block4
ghc --version
ghc -fforce-recomp main.hs -o /tmp/text
/tmp/text
wc -l third_lines.txt urls.txt headers.txt
iconv -f UTF-8 -t CP866 headers.txt >/tmp/expected
cmp /tmp/expected headers_cp866.txt
cat >L1.html <<'EOF'
<a href="https://example.org/a">A</a>
<A HREF="https://example.org/b">B</A>
<a class="x" href="https://example.org/c">C</a>
<h2>First</h2>
<H3>Second
line</H3>
EOF
/tmp/text
wc -l urls.txt headers.txt
printf 'expected 3 URL and 2 heading lines; observed above\n'
