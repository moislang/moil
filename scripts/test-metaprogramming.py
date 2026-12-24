"""Run against a built bootstrap compiler from the repository root."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
compiler = Path(shutil.which(sys.argv[1]) or sys.argv[1]).resolve()
library = root / "bootstrap/library"


def check(*args, status=0, expected=()):
    result = subprocess.run([compiler, *args], capture_output=True, encoding="utf-8",
                            cwd=root, timeout=90, env=env)
    output = result.stdout + result.stderr
    if result.returncode != status or any(word not in output for word in expected):
        raise AssertionError((args, result.returncode, output))
    return output


with tempfile.TemporaryDirectory() as path:
    work = Path(path)
    env = dict(os.environ, TEMP=path, TMP=path, MOIL_LIBRARY_ROOT=str(library),
               MOIL_MEMORY_ROOT=str(library / "memory"))
    (work / "moislang.properties").write_text(
        "project.name = test\nproject.version = 0.1.0\nroot.package = example\n"
        f"source.dir = .\nlibrary.paths = {library.as_posix()}\n")
    file = work / "Main.moi"

    def write(source):
        file.write_text("package example\nimport moilang.library.io.Console\n" +
                        source + "\n", encoding="utf-8", newline="\n")

    def run(source, *expected):
        write(source)
        check("run", file, status=42, expected=expected)

    def reject(source, code="MOISL4046"):
        write(source + "\nfunc main(): int { return 0 }")
        check("check", file, status=1, expected=(code,))

    processor = '''
macro Table(name: string, version: int = 2) on class, struct
@Processor(Table)
class TableProcessor {
 public static method process(context: MacroContext): void {
    context.requireField("id")
    context.generate(template { public method tableName(): string { return context.arguments().name } })
    context.generate(template { public method revision(): int { return context.arguments().version } })
    context.generate(template { public method identifier(): int { return id } })
 }
}
@Table(name: "users")
class User { public var id: int }
'''
    write(processor + '''
func unused(): string { return "deadMarker" }
func main(): int {
 let user = User(40)
 Console.printline(user.tableName())
 return user.identifier() + user.revision()
}
''')
    check("check", file)
    image = work / "probe.mlbc"
    images = {}
    for profile in ("debug", "balanced", "speed", "size"):
        check("build", file, "--opt", profile, "--emit-generated", "--macro-report",
              "--codegen-report", "-o", image,
              expected=("public method tableName()", "@Table", "MLBC bytes"))
        check(image, "run", status=42, expected=("users",))
        images[profile] = image.read_bytes()
        if (b"deadMarker" in images[profile]) != (profile == "debug"):
            raise AssertionError(profile)
    check("build", file, "-o", image)
    if image.read_bytes() != images["balanced"] or len(images["size"]) >= len(images["debug"]):
        raise AssertionError("inconsistent application link")

    reject(processor.replace("context.requireField", "Console.printline"))
    reject(processor.replace("identifier(): int", "identifier(): bool"))
    reject(processor.replace("public var id", "private var id"))
    reject(processor.replace("identifier()", "revision()"))
    reject('''
class Source { public var id: string }
@From(Source) class Destination { public var id: int }
''')
    reject('''
class Wrapper {
 public var value: int
 @Implicit @Convert public static method from(n: int): Wrapper {
    Console.printline(n)
    return Wrapper(n)
 }
}
''')
    reject('''
@Codec class Duplicated {
 @Field(receive: "a") public var b: int
 public var a: int
}
''', "MOISL4044")

    run(r'''
import moilang.library.serialization.json.Json
class User {
 public var id: int
 @Field(produce: "name")
 public var fullName: string
 private var secret: int = 42
}
@From(User)
@Implicit
@Codec
class UserDto {
 @Field(produce: "full_name", receive: "name")
 public var displayName: string
 public var id: int
 @Default
 public var active: bool = true
}
func convert(user: User): UserDto { return user }
func readId(dto: UserDto): int { return dto.id }
func main(): int {
 let user = User(42,"Ana")
 let a = UserDto.from(user)
 let b: UserDto = user
 var c = UserDto("Nobody",0,false)
 c = user
 if b.displayName != a.displayName || convert(user).id != c.id { return 1 }
 if a.active == false { return 2 }
 Console.printline(Json.toString(a).valueOr("bad"))
 return readId(user)
}
''', '{"full_name":"Ana","id":42,"active":true}')
    run(r'''
import moilang.library.serialization.json.Json
macro Table(name: string, version: int = 2) on class
@Table(version: 3, name: "users")
@Codec
class User {
 @Field(receive: "full_name", produce: "name")
 public var fullName: string
}
func main(): int {
 let u = Json.from<User>("{\"full_name\":\"Yuri\"}").valueOr(User(""))
 let text = Json.toString(u).valueOr("")
 Console.printline(text)
 if text == "{\"name\":\"Yuri\"}" { return 42 }
 return 0
}
''', '{"name":"Yuri"}')
    run('''
class Box<T> { public var value: T }
@From(Box<T>) @Implicit class Response<T> { public var value: T }
func main(): int { let x = Box<int>(42); let r: Response<int> = x; return r.value }
''')
    run('''
class Id { public var value: int
 @Implicit @Convert public static method from(value: int): Id { return Id(value) }
}
func main(): int { let id: Id = 42; return id.value }
''')
    run('''
import moilang.library.meta.Meta
@Codec
class Box<T> {
 @Field(produce: "payload", receive: "data")
 public var value: T
 private var secret: int = 1
 public method get(): T { return value }
}
func main(): int {
 let info = Meta.typeOf<Box<string>>()
 Console.printline(info.name())
 if info.kind() != "class" || info.size() != 8 { return 1 }
 let fields = info.fields()
 if fields.len() != 1 { return 2 }
 let f = fields[0]
 if f.name != "value" || f.typeName != "string" { return 3 }
 if f.produce != "payload" || f.receive != "data" { return 4 }
 if f.macros[0] != "Field" || info.macros()[0] != "Codec" { return 5 }
 if info.methods()[0] != "get" || info.genericArguments()[0] != "string" { return 6 }
 if Meta.isClass<Box<string>>() && Meta.isGeneric<Box<int>>() && Meta.isAssignable<int,int>() { return 42 }
 return 7
}
''')
    print("Static metadata, mapping, processor and link checks passed")
