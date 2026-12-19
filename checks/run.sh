set -eu
cd project
java -version
bash scripts/build.sh
java -cp build/fat:libs/funny-runtime.jar selftest.SelfTest
java -jar libs/funnyc.jar examples/growarray.funny --run grow
bash scripts/vc.sh test/vc/broken/*.funny
