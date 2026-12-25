# `zig_click`: A CLI multiplexer based on python [click](https://click.palletsprojects.com/en/stable/)
---
`zig_click` is not an argument parser, it is a CLI multiplexer. It's goal is to make it easy for developers to build command-line tools by providing the following core features:
- **argument interface** - API for defining arguments and options
- **command groups** - package multiple commands into a single binary
- **parsing & invocation** - handles all the token parsing and invokes your application logic with the right inputs

```zig
const std = @import("std");
const zig_click = @import("zig_click");

// commands and arguments support help strings
const sub_cmd = zig_click.Command("subtract", "subtraction with two numbers")
	// customize type hints for the help page
	.argument(zig_click.hintedType(i32, "MINUEND"), "the number to subtract from", .{})
	.argument(zig_click.hintedType(i32, "SUBTRAHEND"), "the amount to subtract", .{})
	.handler(sub);
fn sub(ctx: zig_click.Context, minuend: i32, subtrahend: i32) !void {
	// memory & I/O are done through the context object
	try ctx.stdout.print("{d}\n", .{minuend - subtrahend});
	try ctx.stdout.flush();
}

const sum_cmd = zig_click.Command("sum", "the sum of a list of arguments")
	// support arguments with arbitrarily many values
	.argument(i32, "numbers to sum", .{.kind = .Variadic})
	.handler(sum);
fn sum(ctx: zig_click.Context, addends: []const i32) !void {
	var total: i64 = 0;
	for (addends) |addend| {
		total += @intCast(addend);
	}
	try ctx.stdout.print("{d}\n", .{total});
	try ctx.stdout.flush();
}

// package multiple commands into a single binary via groups
const math_grp = zig_click.Group("math", "a collection of math operators")
	.subcommand(sub_cmd)
	.subcommand(sum_cmd);

pub fn main(init: std.process.init) !void {
	try math_grp.main(init);
}
```
## Installation
TODO
## Documentation
### Command
A single executable program. Can accept zero or more inputs. `CommandStruct` is the underlying struct for containing data and functionality.
#### `Command(comptime name: []const u8, comptime help: []const u8) CommandStruct`
##### Arguments
- `name`: `comptime []const u8` - name of your command. this will be the name displayed in help test and what user will type to invoke this command. can only contain alphanumeric, `-` and `_` characters
- `help`: `comptime []const u8` - a descriptive message for the purpose and usage of this command
##### Return Value
- `CommandStruct`: A command stub initialized with the provided name and help message. expected to be chained with other methods to construct the command. A command is incomplete until it's `handler()` has been registered
### Command Group
A collection of subcommands and subgroups under a single executable object.
#### `Group(comptime name: []const u8, comptime help: []const u8) GroupStruct`
##### Arguments
- `name`: `comptime []const u8` - name of your command. this will be the name displayed in help test and what user will type to invoke this command. can only contain alphanumeric, `-` and `_` characters
- `help`: `comptime []const u8` - a descriptive message for the purpose and usage of this command
##### Return Value
- `GroupStruct` - A group stub initialized with the provided name and help message. expected to be chained with other methods to construct the group.
#### method `subcommand(command_struct: comptime CommandStruct) GroupStruct`
Attach a subcommand to the group
##### Arguments
- `command_struct`: `comptime CommandStruct` - the command to be added under this group
##### Return Value
- `GroupStruct` - The command group returned with subcommand attached, for adding further subcommands/subgroups
#### method `subgroup(group_struct: comptime GroupStruct) GroupStruct`
Attach a subgroup to the group
##### Arguments
- `group_struct`: `comptime GroupStruct` - the group to be added under this group
##### Return Value
- `GroupStruct` - The command group returned with subgroup attached, for adding further subcommands/subgroups
### Application Logic
#### method `main(init: std.process.Init) !void`
used to invoke the Command or Command Group in your zig executable. To be called for *exactly one* Command or Group in your application main function.
##### Arguments
- `init`: `std.process.Init`
#### method `handler(handler_fn: HandlerT) Self`
registers application logic to be executed when the Command or Command Group is specified in runtime command line input. handlers of Command Groups are executed before the handlers of its subcommands or subgroups.

Must be called *after* all inputs are registered on the command/group.
##### Arguments
- `handler_fn` - the handler function. function signature reflects the command/group's inputs.
##### Return Value
- the `CommandStruct` or `GroupStruct` representing the command/group with handler attached.
### Inputs
#### method `argument(comptime arg_t: anytype, comptime help: []const u8, comptime cfg: ArgumentConfig(arg_t)) Self`
a positional command-line argument. Only supported for Commands.
##### Arguments
- `arg_t`: `comptime` - argument type. can be either:
	- a raw type, e.g. `[]const u8`, `bool` or `usize`. see \_
	- `zig_click.Types` enum value
	- `zig_click.HintedType`
- `help`: `comptime []const u8` - a descriptive message for the purpose and usage of this argument
- `cfg`: `comptime ArgumentConfig(arg_t)`
	- `kind`: `ArgumentKind`
		- `.Positional`: matches a single token/value
		- `.Variadic`: matches arbitrarily many tokens (including 0)
		- `.Passthrough`: matches arbitrarily many tokens (including 0) following a `--` token
		- `.Command`: special argument type for internal use
	- `handler`: `fn(Context, []cosnt u8) !arg_t` - Custom function to parse tokens into `arg_t` type. Some basic types come with a default handler.
##### Return Value
- the `CommandStruct` or `GroupStruct` representing the command/group e.g. for adding further inputs
#### method `option(comptime op_t: anytype, comptime help: []const u8, comptime cfg: OptionConfig) Self`
##### Arguments
- `op_t`: `comptime` -  type. can be either:
	- a raw type, e.g. `[]const u8`, `bool` or `usize`.
	- `zig_click.Types` enum value
	- `zig_click.HintedType`
- `help`: `comptime []const u8` - a descriptive message for the purpose and usage of this 
- `cfg`: `comptime OptionConfig(op_t)`
	- `long`: `?[]const u8` - optional. a longflag to name the option. at least one of `long` or `short` must be defined
	- `short`: `?[]const u8` - optional. a shortflag to name the option. at least one of `long` or `short` must be defined
	- `default`: `?op_t` - optional default value for the option. When not specified, the option's value is null when not specified in command line inputs. Only for non-variadic options.
	- `handler`: `?fn(Context, []const u8) !op_t` - a function to parse tokens into `op_t` type. Some basic types come with a default handler.
	- `variadic`: `bool` - default `false`. when true, the option can be specified any number of times and all its values returned as a slice. when false, the option only carries one value.
##### Return Value
- the `CommandStruct` or `GroupStruct` representing the command/group e.g. for adding further inputs

#### method `flag(comptime help: []const u8, comptime cfg: FlagConfig) Self`
##### Arguments
- `help`: `comptime []const u8` - a descriptive message for the purpose and usage of this 
- `cfg`: `comptime FlagConfig`
	- `kind`: `FlagKind`
		- `.Boolean` - naming this flag in command line input returns a `true` value. Omitting this value defaults the flag to `false`
		- `.Count` - the flag's value is the number of times it is named in command line input
	- `long`: `?[]const u8` - optional. a longflag to name the flag. at least one of `long` or `short` must be defined. For boolean flags, optionally specify a second 'negative' flag separated by a backslash (`\`) which returns `false` when named.
	- `short`: `?[]const u8` - optional. a shortflag to name the flag. at least one of `long` or `short` must be defined. For boolean flags, optionally specify a second 'negative' flag separated by a backslash (`\`) which returns `false` when named.
##### Return Value
- the `CommandStruct` or `GroupStruct` representing the command/group e.g. for adding further inputs

### `Context`
A stand in for `std.process.Init`.
#### Fields
- `io`: `std.Io`
- `gpa`: `std.mem.Allocator`
- `arena`: `*std.heap.ArenaAllocator`
- `environ_map`: `*const std.process.Environ.Map`
- `stdin`: `*std.Io.Reader` - only reads from `stdin` via this reader are mocked by `CliRunner`
- `stdout`: `*std.Io.Writer` - only writes to `stderr` through this writer are captured by `CliRunner`
- `stderr`: `*std.Io.Writer` - only writes to `stderr` through this writer are captured by `CliRunner`
#### method `put(k: []const u8, v: anytype) !void`
store a value `v` at key `k` in the context. When used within a command group's handler, can persist information that subgroup or subcommand handlers can read later. *The reader must know the type when attempting to read the value at this key*
##### Arguments
- `k`: `[]const u8` - the key to store the value at
- `v`: `anytype` - the value to store. can by any type.
#### method `get(comptime T: type, k: []const u8) ?T`
Get the value of type `T` at key `k`.
##### Arguments
- `T`: `comptime type` - the expected type of value
- `k`: `[]const u8` - the key to look up
##### Return Value
- `?T` - the value stored at the key (if previously set). otherwise `null`

### `testing.CliRunner`
Enables commands and command groups to be invoked via code e.g. for tests & captures the output & result.
#### `.init(comptime c: anytype) CliRunner`
##### Arguments
- `c`: `CommandStruct` or `GroupStruct` - to invoke with our runner
#### method `run(io: std.Io, allocator: std.mem.Allocator, cfg: RunnerConfig) !RunResult`
##### Arguments
- `io`: `std.Io`
- `allocator`: `std.mem.Allocator`
- `cfg`: `testing.RunnerConfig`
##### Return Value
- `RunResult` containing `stdout`, `stderr` contents and any error returned by invoking the command. caller is expect to invoke `.deinit()` on the returned object. *note: `std.debug.print()` is not captured*
#### method `runTest(cfg: RunnerConfig, expected: RunResult) !void`
A convenience test method that utilizes `run()` method and produces testing assertions against the run result and expected run result.
##### Arguments
- `cfg`: `testing.RunnerConfig`
- `expected`: `RunResult` - the expected stdout, stderr and error result from running the command with specified config.
##### Return Value
- assertion errors from the test function; otherwise `void`
#### `testing.RunResult`
##### Fields
- `err`: `?anyerror`; default `null`
- `stdout`: `[]const u8`; default `""`
- `stderr` `[]const u8`; default `""`
- `allocator`: `?std.mem.Allocator`; set by internal tools only. used for deinitialization
### Types
#### `Types`
##### Enum
- `BOOL` - alias for `bool`
- `TEXT` - alias for `[]cons u8`
- `STRING` - alias for `[]cons u8`
- `LINE` - alias for `[]cons u8`
- `SIZE` - alias for `usize`
- `COUNT` - alias for `usize`
- `LENGTH` - alias for `usize`
- `I8` - alias for `i8`
- `I16` - alias for `i16`
- `I32` - alias for `i32`
- `I64` - alias for `i64`
- `U8` - alias for `u8`
- `U16` - alias for `u16`
- `U32` - alias for `u32`
- `U64` - alias for `u64`
- `F16` - alias for `f16`
- `F32` - alias for `f32`
- `F64` - alias for `f64`

#### `HintedType(comptime t: type, comptime hint: []const u8) HintedTypeStruct`
Wrapper around native zig types to supply custom type names to help messages.
##### Arguments
- `t`: `comptime type` - the underlying type to use in code
- `hint`: `comptime []const u8` - type hint to display in help messages
##### Return Value
- `HintedTypeStruct` - represents the type + hint