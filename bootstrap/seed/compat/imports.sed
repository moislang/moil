# The predecessor resolves functions through their package import.
/^import mois\.compiler\.(analysis\.result|backend\.native)$/b
/^import mois\.compiler\.[[:alnum:]_]+\./d

# Only the staged seed project needs the predecessor's package names.
s/^import moilang\.library\.io\.Console$/import builtin.io.console.Console/
s/^import moilang\.library\.runtime\.Runtime$/import builtin.runtime.Runtime/

# The staged library bridges the predecessor's raw byte primitives.
s/Runtime\.readBytes\(/readBytes(/g
s/Runtime\.writeBytes\(/write_bytes(/g

# Only the predecessor uses the historical spelling for void signatures.
s/(\): |-> )void([^[:alnum:]_]|$)/\1unit\2/g

# The predecessor requires an explicit launch even for a declared Pulsar worker.
s/^([[:space:]]*)vmTask\(/\1pulsar vmTask(/

# The pinned root cannot resolve function type parameters. Specialize only
# the signatures used in the staged compiler. Self-hosted sources stay generic.
s/^func containsValue<T>\(xs: T\[\], v: T\)/func containsValue(xs: int[], v: int)/
/^func emptyArray<T>\(\): T\[\] \{/,/^\}/ {
    /^func emptyArray/ i\
func emptyStrings(): string[] { var values: string[] = [] return values }
    s/emptyArray<T>/emptyIntegers/
    s/T\[\]/int[]/g
}
s/emptyArray<int>\(\)/emptyIntegers()/g
s/emptyArray<string>\(\)/emptyStrings()/g

# The predecessor only needs the token writer, without the codec interface.
/^import moilang[.]library[.]serialization[.]Writer$/d
s/^class JsonWriter : Writer /class JsonWriter /
/^    public method put(Text|Key).*textBytes/d
