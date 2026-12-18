const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena;

    const grid = try get_data(io, arena.allocator());
    const p1 = part1(&grid);
    const p2 = part2(&grid);
    std.debug.print("{any}\n", .{p1});
    std.debug.print("{any}\n", .{p2});
}

pub fn part1(grid: *const Grid) usize {
    var count: usize = 0;
    for (0..grid.height) |y| {
        for (0..grid.width) |x| {
            const max = grid.min_dist(x, y);

            for (1..max + 1) |delta| {
                if (grid.check_square(Point{ .x = x, .y = y }, Delta{ .dx = @as(i64, @intCast(delta)), .dy = 0 })) {
                    count += 1;
                }
            }
        }
    }
    return count;
}
pub fn part2(grid: *const Grid) usize {
    var count: usize = 0;
    for (0..grid.height) |y| {
        for (0..grid.width) |x| {
            const max = grid.total_dist(x, y);
            const p = Point{ .x = x, .y = y };
            for (1..max + 1) |delta| {
                for (0..delta) |r| {
                    const d = Delta{ .dx = @as(i64, @intCast(delta - r)), .dy = @as(i64, @intCast(r)) };
                    if (grid.check_square(p, d)) {
                        count += 1;
                    }
                }
            }
        }
    }
    return count;
}

const Grid = struct {
    width: usize,
    height: usize,
    data: []bool,
    pub fn init(allocator: std.mem.Allocator, data: std.ArrayList([]bool)) !Grid {
        const height = data.items.len;
        const width = data.items[0].len;
        var mem: []bool = try allocator.alloc(bool, width * height);
        for (data.items, 0..) |slice, i| {
            @memcpy(mem[i * width .. (i + 1) * width], slice);
        }
        return Grid{ .width = width, .height = height, .data = mem };
    }
    pub fn get_point(self: *const Grid, x: usize, y: usize) ?bool {
        if ((x >= self.width) or (y >= self.height)) {
            return null;
        }
        const coord = y * self.width + x;
        return self.data[coord];
    }
    pub fn min_dist(self: *const Grid, x: usize, y: usize) usize {
        if ((x >= self.width) or (y >= self.height)) {
            return 0;
        }
        const dx: usize = self.width - x - 1;
        const dy: usize = self.height - y - 1;
        return if (dx > dy) dy else dx;
    }
    pub fn total_dist(self: *const Grid, x: usize, y: usize) usize {
        if ((x >= self.width) or (y >= self.height)) {
            return 0;
        }
        const dx: usize = self.width - x - 1;
        const dy: usize = self.height - y - 1;
        return dx + dy;
    }
    pub fn deinit(self: *const Grid, allocator: std.mem.Allocator) void {
        allocator.free(self.data);
    }
    pub fn check_square(self: *const Grid, point: Point, delta: Delta) bool {
        if (!(self.get_point(point.x, point.y) orelse false)) {
            return false;
        }
        var ndelta = delta;
        var npoint = point;
        for (0..3) |_| {
            const mnext = npoint.add_delta(&ndelta);
            if (mnext) |next| {
                if (!(self.get_point(next.x, next.y) orelse false)) {
                    return false;
                }
                ndelta = ndelta.rotate();
                npoint = next;
            } else {
                return false;
            }
        }
        return true;
    }
};

const Delta = struct {
    dx: i64,
    dy: i64,
    pub fn rotate(self: *const Delta) Delta {
        return Delta{ .dx = -self.dy, .dy = self.dx };
    }
};

const Point = struct {
    x: usize,
    y: usize,
    pub fn add_delta(self: *const Point, delta: *const Delta) ?Point {
        const new_x: i64 = @as(i64, @intCast(self.x)) + delta.dx;
        const new_y: i64 = @as(i64, @intCast(self.y)) + delta.dy;
        if ((new_x < 0) or (new_y < 0)) {
            return null;
        }
        return Point{ .x = @intCast(new_x), .y = @intCast(new_y) };
    }
};

pub fn get_data(io: std.Io, allocator: std.mem.Allocator) !Grid {
    const content = try std.Io.Dir.cwd().readFileAlloc(io, "d3.txt", allocator, .unlimited);
    defer allocator.free(content);

    var lines = std.mem.tokenizeScalar(u8, content, '\n');

    var lines_storage: std.ArrayList([]bool) = .empty;

    while (lines.next()) |line| {
        var nums: []bool = try allocator.alloc(bool, line.len);
        for (line, 0..) |char, i| {
            if (char == '.') {
                nums[i] = false;
            } else if (char == '#') {
                nums[i] = true;
            } else {
                return error.UnknownChar;
            }
        }

        try lines_storage.append(allocator, nums);
    }
    return Grid.init(allocator, lines_storage);
}
