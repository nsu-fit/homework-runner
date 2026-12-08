set -u
python --version
rc=0
for t in test_parser.py test_checker.py test_hw4.py; do
 echo "=== $t ==="; python "$t" || rc=1
done
echo "=== known semantic regression ==="
printf '%s\n' 'pair(p:int) returns a:int,b:int { a=p; b=p; }' 'f() returns r:int uses x,y { x,y=pair(); x[0]=1; y=2; r=length(x); }' | python checker.py; echo "checker exit=$?"
exit "$rc"
