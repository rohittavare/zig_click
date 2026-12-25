const std = @import("std");
const zig_click = @import("zig_click");

// commands and arguments support help strings
const sub_cmd = zig_click.Command("subtract", "subtraction with two integers")
    // customize type hints for the help page
    .argument(zig_click.hintedType(i32, "MINUEND"), "the number to subtract from", .{})
    .argument(zig_click.hintedType(i32, "SUBTRAHEND"), "the amount to subtract", .{})
    .handler(sub);
fn sub(ctx: zig_click.Context, minuend: i32, subtrahend: i32) !void {
    // memory & I/O are done through the context object
    try ctx.stdout.print("{d}\n", .{minuend - subtrahend});
    try ctx.stdout.flush();
}

const sum_cmd = zig_click.Command("sum", "the sum of a list of integers")
    // support arguments with arbitrarily many values
    .argument(i32, "numbers to sum", .{ .kind = .Variadic })
    .handler(sum);
fn sum(ctx: zig_click.Context, addends: []const i32) !void {
    var total: i64 = 0;
    for (addends) |addend| {
        total += @intCast(addend);
    }
    try ctx.stdout.print("{d}\n", .{total});
    try ctx.stdout.flush();
}

const mul_cmd = zig_click.Command("multiply", "the product of a list of integers")
    .argument(i32, "numbers to sum", .{ .kind = .Variadic })
    .handler(mul);
fn mul(ctx: zig_click.Context, multiplicands: []const i32) !void {
    var total: i64 = if (multiplicands.len == 0) 0 else 1;
    for (multiplicands) |multiplicand| {
        total *= multiplicand;
    }
    try ctx.stdout.print("{d}\n", .{total});
    try ctx.stdout.flush();
}

// package multiple commands into a single binary via groups
pub const math_grp = zig_click.Group("math", "a collection of math operators")
    .subcommand(sub_cmd)
    .subcommand(sum_cmd)
    .subcommand(mul_cmd);
