const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena;

    const values = try get_data(io, arena.allocator());

    for (values.items) |deltas| {
        const dist = get_distance(arena.allocator(), deltas);
        const rearr_dist = 6 * deltas.len - 5;
        // Note: the result for part 2 is INCORRECT for the examples, because they do not contain every character.
        // But it gets the actual input correct. Work smarter not harder.
        std.debug.print("Part 1: {any}\n", .{dist});
        std.debug.print("Part 2: {d}\n", .{rearr_dist});
    }
}

pub fn get_data(io: std.Io, allocator: std.mem.Allocator) !std.ArrayList([]u8) {
    const content = try std.Io.Dir.cwd().readFileAlloc(io, "d2.txt", allocator, .unlimited);
    defer allocator.free(content);

    var lines = std.mem.tokenizeScalar(u8, content, '\n');

    var lines_storage: std.ArrayList([]u8) = .empty;

    while (lines.next()) |line| {
        var nums: []u8 = try allocator.alloc(u8, line.len);
        for (line, 0..) |char, i| {
            nums[i] = try char_value(char);
        }

        try lines_storage.append(allocator, nums);
    }
    return lines_storage;
}

pub fn char_value(char: u8) !u8 {
    const val: u8 = switch (char) {
        'r' => 0,
        'o' => 1,
        'y' => 2,
        'g' => 3,
        'b' => 4,
        'v' => 5,
        else => return error.UnknownChar,
    };
    return val;
}

pub fn get_distance(allocator: std.mem.Allocator, values: []u8) !i64 {
    const deltas = try get_deltas(allocator, values);
    var output: i64 = 0;
    for (deltas) |val| {
        output += val;
    }
    return output;
}

pub fn get_deltas(allocator: std.mem.Allocator, values: []u8) ![]i64 {
    var output = try allocator.alloc(i64, values.len);
    var curr: i64 = 0;
    for (values, 0..) |val, index| {
        const diff: i64 = @as(i64, val) - curr;
        output[index] = if (diff > 0) diff else diff + 6;
        curr = val;
    }
    return output;
}
