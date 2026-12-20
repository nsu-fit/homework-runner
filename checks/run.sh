set -eu
java -version
python3 -m unittest discover -s t1/tests -v
python3 -m t1.tests.check_course
