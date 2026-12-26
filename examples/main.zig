const std = @import("std");
const zig_click = @import("zig_click");

const base_64 = @import("base_64.zig");
const math = @import("math.zig");

const examples = zig_click.Group("examples", "example scripts utilizing the `zig_click` library")
    .subgroup(math.math_grp)
    .subgroup(base_64.base_64);
pub fn main(init: std.process.Init) !void {
    try examples.main(init);
}
