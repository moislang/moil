"""Regression tests for compile-time Macros and static JSON codecs."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
fixtures = root / "bootstrap/fixtures/projects"
compiler = Path(shutil.which(sys.argv[1]) or sys.argv[1]).resolve()
library = root / "bootstrap/library"


def check(*args, status=42, expected=()):
    result = subprocess.run([compiler, *args], capture_output=True, encoding="utf-8",
                            cwd=root, timeout=45, env=env)
    output = result.stdout + result.stderr
    if result.returncode != status or any(word not in output for word in expected):
        raise AssertionError((args, result.returncode, output))


with tempfile.TemporaryDirectory() as path:
    work = Path(path)
    env = dict(os.environ, TEMP=path, TMP=path, MOIL_LIBRARY_ROOT=str(library),
               MOIL_MEMORY_ROOT=str(library / "memory"))
    check("run", fixtures / "codec/Main.moi", expected=('{"id":42,"full_name":"Yuri"}',))
    check("run", fixtures / "httpCodec/Main.moi", status=38)
    (work / "moislang.properties").write_text(
        "project.name = test\nproject.version = 0.1.0\nroot.package = example\n"
        f"source.dir = .\nlibrary.paths = {library.as_posix()}\n")
    file = work / "Main.moi"
    header = ("package example\nimport moilang.library.serialization.json.Json\n"
              "import moilang.library.io.Console\n")

    def run(source, *expected):
        file.write_text(header + source + "\n", encoding="utf-8")
        check("run", file, expected=expected)

    run(r'''
import moilang.library.serialization.json.JsonWriter
func main(): int {
 let writer = JsonWriter()
 writer.initialize()
 writer.beginArray()
 var i = 0
 while i < 8 {
    writer.beginObject()
    writer.putKey("id")
    writer.writeInteger(i)
    writer.endObject()
    writer.beginArray()
    writer.writeBoolean(true)
    writer.endArray()
    i = i + 1
 }
 writer.endArray()
 if writer.isValid() == false { return 1 }
 if writer.frames.len() != 2 { return 2 }
 let snapshot = writer.bytes()
 var output = writer.takeBytes()
 if writer.isValid() || output.len() != snapshot.len() { return 3 }
 writer.initialize()
 writer.writeNull()
 if output[0] != 91 || output[output.len() - 1] != 93 { return 4 }
 if bytesText(writer.takeBytes()) != "null" { return 5 }
 output[0] = 0
 if snapshot[0] != 91 { return 6 }
 return 42
}
''')

    run(r'''
import moilang.library.core.Result
import moilang.library.serialization.DecodingError
@Codec
class User { public var id: int }
func main(): int {
 let user = User(42)
 let text = Json.toString(user).valueOr("")
 let outcome: Result<User, DecodingError> = Json.from(text)
 let other = outcome.valueOr(User(0))
 return other.id
}
''')

    run(r'''
func main(): int {
 if Json.from<int8>("-128").isSuccess() == false { return 1 }
 if Json.from<int8>("128").isSuccess() { return 2 }
 if Json.from<int>("2147483648").isSuccess() { return 3 }
 if Json.from<int>("-2147483648").isSuccess() == false { return 4 }
 if Json.from<int64>("9223372036854775807").isSuccess() == false { return 5 }
 if Json.from<int64>("9223372036854775808").isSuccess() { return 6 }
 if Json.from<int64>("-9223372036854775808").isSuccess() == false { return 7 }
 return 42
}
''')

    run(r'''
@Codec
@Strict
class User {
 public var id: int
 @Default
 public var label: string = "test"
}
func main(): int {
 let user = User(0,"")
 let out = Json.from<User>("{\"id\":42}").valueOr(user)
 if out.label != "test" { return 1 }
 if Json.from<User>("{\"id\":42,\"more\":[]}").isSuccess() { return 2 }
 if Json.from<User>("{\"id\":42,\"\\u0069d\":7}").isSuccess() { return 3 }
 if Json.from<User>("{\"id\":false}").isSuccess() { return 4 }
 if Json.from<User>("{}").isSuccess() { return 5 }
 if Json.from<User>("[]").isSuccess() { return 6 }
 if Json.from<User>("{\"id\":42}[]").isSuccess() { return 7 }
 let escaped = Json.from<string>("\"\\ud83d\\ude00\\u0000\\n\"").valueOr("")
 Console.printline(Json.toString(escaped).valueOr("bad"))
 return out.id
}
''', '"\U0001f600\\u0000\\u000a"')

    run(r'''
@Codec
class User { public var id: int
 public var name: string
 public constructor(id: int, name: string) { this.id = id; this.name = name }
}
@Codec
class Box<T> { public var data: T
 public var flags: bool[] }
func main(): int {
 let user = User(42, "Yuri")
 let box = Box<User>(user, [true,false])
 let output = Json.toString(box).valueOr("bad")
 Console.printline(output)
 let result = Json.from<Box<User>>(output)
 if result.isSuccess() == false { return 1 }
 let x = result.valueOr(box)
 Console.printline(Json.toString(x).valueOr("fail"))
 return 42
}
''', '{"data":{"id":42,"name":"Yuri"},"flags":[true,false]}')

    run(r'''
@Codec
enum Color { Red, Blue }
func main(): int { let text = Json.toString(Color.Red).valueOr("bad"); Console.printline(text); if Json.from<Color>(text).isSuccess() { return 42 } return 0 }
''', '"Red"')

    run(r'''
import moilang.library.serialization.Writer
import moilang.library.serialization.Reader
class Change {
 public static method encode(writer: Writer, data: int): void { writer.writeInteger(data + 1) }
 public static method decode(reader: Reader): int { return reader.takeInteger() - 1 }
}
@Codec
class User {
 @Use(Change)
 public var id: int
}
func main(): int {
 let user = User(42)
 let text = Json.toString(user).valueOr("")
 Console.printline(text)
 let other = Json.from<User>(text).valueOr(User(0))
 return other.id
}
''', '{"id":43}')

    run(r'''
import moilang.library.collections.array.Array
import moilang.library.collections.map.LinearMap
func main(): int {
 let map = LinearMap<string,int>()
 map.put("age",42)
 let arr = Array<int>()
 arr.append(1)
 let a = Json.toString(arr).valueOr("bad")
 let b = Json.toString(map).valueOr("bad")
 Console.printline(a)
 Console.printline(b)
 if Json.from<Array<int>>(a).isSuccess() && Json.from<LinearMap<string,int>>(b).isSuccess() { return 42 }
 return 0
}
''', '[1]', '{"age":42}')

    run(r'''
@Codec
class User {
 @Include
 private var id: int
 public constructor(id: int) { this.id = id }
 public method value(): int { return id }
}
func main(): int {
 let input = Json.encode(User(42))
 var empty: int[] = []
 let other = Json.decode<User>(input.valueOr(empty)).valueOr(User(0))
 return other.value()
}
''')

    run(r'''
import moilang.library.serialization.DecodingError
macro Payload(name: string, version: int = 1, audit: bool = true) on class, struct
@Payload("user")
@Codec
struct User {
 public var id: int
 @Ignore
 public var cache: string
}
func main(): int {
 let bad = Json.from<User>("{\r\n \"id\":true}")
 if bad.isSuccess() { return 1 }
 let error = bad.errorOr(DecodingError(0,0,""))
 if error.offset != 9 || error.line != 2 { return 2 }
 let json = "{\"nested\":{\"other\":[42]},\"id\":42}"
 let u = Json.from<User>(json).valueOr(User { id: 0, cache: "" })
 if Json.toString(u).valueOr("") != "{\"id\":42}" { return 3 }
 if Json.decode<string>([34,255,34]).isSuccess() { return 4 }
 if Json.from<int>("1.0").isSuccess() { return 5 }
 if Json.from<int>("1e2").isSuccess() { return 6 }
 if Json.from<User>("{\"nested\":{\"a\":1,\"a\":1},\"id\":1}").isSuccess() { return 7 }
 return u.id
}
''')

    run(r'''
@Encode
class Output { public var id: int }
@Decode
class Input { public var id: int }
func main(): int {
 let text = Json.toString(Output(42)).valueOr("")
 let u = Json.from<Input>(text).valueOr(Input(0))
 return u.id
}
''')

    run(r'''
@Encode
class Node { public var children: Node[] }
func main(): int {
 var children: Node[] = []
 let tree = Node(children)
 children.push(tree)
 if Json.toString(tree).isSuccess() { return 1 }
 return 42
}
''')

    def reject(code, source):
        if "func main" not in source:
            source += "\nfunc main(): int { return 0 }"
        file.write_text(header + source + "\n", encoding="utf-8")
        check("build", file, "-o", work / "test.mlbc", status=1, expected=(code,))

    reject('MOISL4044', r'''
macro Table(id: int) on class
@Table("oops") class Foo {}
''')
    reject('MOISL4044', r'''
macro Table() on field
@Table class Foo {}
''')
    reject('MOISL4044', r'''
macro Table() on class
macro Table() on class
''')
    reject('MOISL4044', r'''
@Codec @Encode class Foo {}
''')
    reject('MOISL4044', r'''
@Codec class Foo { @Field(produce: "a", receive: "a") public var b: int
 public var a: int }
func main(): int { Json.toString(Foo(1,2)); return 0 }
''')
    reject('MOISL4045', r'''
@Encode class Foo { public var a: int }
func main(): int { Json.from<Foo>("{}"); return 0 }
''')
    reject('MOISL4045', r'''
class Foo { public var a: int }
func main(): int { Json.toString(Foo(1)); return 0 }
''')
    reject('MOISL4045', r'''
@Codec class Foo { public var a: int
 public constructor(value: int) { a = value } }
func main(): int { Json.from<Foo>("{}"); return 0 }
''')
    reject('MOISL4006', r'''
import moilang.library.net.http.HttpSockets
func main(): int { let socket = HttpSockets(); return socket.write("abc",0,3) }
''')
    # The single-file analyzer can validate Macro declarations without
    # resolving external library imports.
    marker = '@Table("invalid")'
    source = f"package example\nmacro Table(id: int) on class\n{marker} class User {{}}\n"
    file.write_text(source, encoding="utf-8", newline="\n")
    analysis = subprocess.run([compiler, "analyze", file, "--schema-version", "4"],
                              capture_output=True, cwd=root, env=env, timeout=45)
    diagnostic = json.loads(analysis.stdout)["diagnostics"][0]
    if (analysis.returncode != 1 or diagnostic["code"] != 4044 or
            source[diagnostic["start"]:diagnostic["end"]] != marker):
        raise AssertionError(diagnostic)
    print("Macro and JSON codec checks passed")
