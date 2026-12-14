set -eu
java -version
mkdir -p /tmp/classes /tmp/canonical /tmp/emitted
find funny-lexer/src/main/java funny-parser/src/main/java funny-analyzer/src/main/java funny-ir/src/main/java -name '*.java' >/tmp/sources
javac -d /tmp/classes @/tmp/sources
java -cp /tmp/classes org.example.IrTests 400
cat >/tmp/independent.funny <<'EOF'
grow() returns a:int[] { a[0]=42; a[3]=17; }
pair(x:int) returns a:int,b:int { a=x+1; b=x-1; }
swapped(x:int) returns a:int,b:int { b,a=pair(x); }
EOF
java -cp /tmp/classes org.example.Jvm /tmp/independent.funny -o /tmp/emitted --class Independent --run grow --expect '[[42, 0, 0, 17]]'
java -cp /tmp/classes org.example.Jvm /tmp/independent.funny -o /tmp/emitted --class Independent --run swapped 7 --expect '[6, 8]'
javap -c -s -classpath /tmp/emitted Independent
echo INDEPENDENT_FINISH
cat >/tmp/ImmutableIntArray.java <<'EOF'
import java.util.Arrays;

/** Runtime representation of a Funny array on the JVM. */
public final class ImmutableIntArray {
    private final int[] data;

    // The caller owns this array and gives up its reference.
    private ImmutableIntArray(int[] ownedData) {
        data = ownedData;
    }

    public static ImmutableIntArray of(int... elems) {
        return copyOf(elems);
    }

    public static ImmutableIntArray copyOf(int[] src) {
        return new ImmutableIntArray(src.clone());
    }

    public int length() {
        return data.length;
    }

    public int get(int idx) {
        return data[idx];
    }

    public ImmutableIntArray with(int idx, int value) {
        if (idx < 0) {
            throw new ArrayIndexOutOfBoundsException(idx);
        }
        if (idx == Integer.MAX_VALUE) {
            throw new OutOfMemoryError("Required array length exceeds the JVM limit");
        }
        int[] updated = Arrays.copyOf(data, Math.max(data.length, idx + 1));
        updated[idx] = value;
        return new ImmutableIntArray(updated);
    }
}

EOF
cat >/tmp/Probe.java <<'EOF'
public class Probe { public static void main(String[] args) throws Exception { try { System.out.println(Independent.grow()); } catch (LinkageError e) { System.out.println("CANONICAL_ABI_FAILURE "+e); } } }
EOF
javac -d /tmp/canonical /tmp/ImmutableIntArray.java
javac -cp /tmp/canonical:/tmp/emitted -d /tmp/canonical /tmp/Probe.java
java -cp /tmp/canonical:/tmp/emitted Probe
