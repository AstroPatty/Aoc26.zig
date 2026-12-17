const std = @import("std");

const Counts = struct {
    unique: std.ArrayList(usize),
    counts: std.ArrayList(usize),
    pub fn deinit(self: *Counts, allocator: std.mem.Allocator) void {
        self.unique.deinit(allocator);
        self.counts.deinit(allocator);
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const allocator = init.gpa;

    var numbers = try get_numbers(io, allocator);
    defer numbers.deinit(allocator);

    var counts = try get_counts(allocator, &numbers);
    defer counts.deinit(allocator);

    const least = try get_sort(allocator, &counts, false);
    const greatest = try get_sort(allocator, &counts, true);

    defer allocator.free(least);
    defer allocator.free(greatest);

    var val_least: usize = 1;
    var val_greatest: usize = 1;

    for (least[0..3], greatest[0..3]) |index_least, index_greatest| {
        val_least *= counts.unique.items[index_least];
        val_greatest *= counts.unique.items[index_greatest];
    }

    std.debug.print("1. {d}\n", .{val_greatest});
    std.debug.print("2. {d}\n", .{val_least});
}

pub fn get_sort(allocator: std.mem.Allocator, counts: *Counts, invert: bool) ![]usize {
    const indices = try allocator.alloc(usize, counts.unique.items.len);
    for (indices, 0..) |*idx, i| {
        idx.* = i;
    }

    const SortContext = struct {
        counts: *Counts,
        pub fn greaterThan(ctx: @This(), a: usize, b: usize) bool {
            return ctx.counts.counts.items[a] > ctx.counts.counts.items[b];
        }

        pub fn lessThan(ctx: @This(), a: usize, b: usize) bool {
            return ctx.counts.counts.items[a] < ctx.counts.counts.items[b];
        }
    };
    if (invert) {
        std.mem.sort(usize, indices, SortContext{ .counts = counts }, SortContext.greaterThan);
    } else {
        std.mem.sort(usize, indices, SortContext{ .counts = counts }, SortContext.lessThan);
    }
    return indices;
}

pub fn get_numbers(io: std.Io, allocator: std.mem.Allocator) !std.ArrayList(usize) {
    const content = try std.Io.Dir.cwd().readFileAlloc(io, "d1.txt", allocator, .unlimited);
    defer allocator.free(content);

    var numbers: std.ArrayList(usize) = try std.ArrayList(usize).initCapacity(allocator, content.len);

    var lines = std.mem.tokenizeScalar(u8, content, '\n');
    while (lines.next()) |raw_line| {
        const line = std.mem.trimEnd(u8, raw_line, "\r");
        const num = try std.fmt.parseInt(usize, line, 10);
        try numbers.append(allocator, num);
    }
    return numbers;
}

pub fn get_counts(allocator: std.mem.Allocator, values: *std.ArrayList(usize)) !Counts {
    var map: std.AutoHashMap(usize, usize) = std.AutoHashMap(usize, usize).init(allocator);
    defer map.deinit();
    for (values.items) |val| {
        const cur = map.get(val) orelse 0;
        try map.put(val, cur + 1);
    }

    var unique: std.ArrayList(usize) = .empty;
    var counts: std.ArrayList(usize) = .empty;

    var it = map.iterator();

    while (it.next()) |pair| {
        try unique.append(allocator, pair.key_ptr.*);
        try counts.append(allocator, pair.value_ptr.*);
    }

    return Counts{ .unique = unique, .counts = counts };
}
