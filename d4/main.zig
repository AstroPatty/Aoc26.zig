const std = @import("std");

const Barcode = []?u8;

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena;
    const data = try get_data(io, arena.allocator());
    const p1_result: usize = p1(data);
    const p2_result: usize = try p2(arena.allocator(), data);
    std.debug.print("{any}\n", .{p1_result});
    std.debug.print("{any}\n", .{p2_result});
}

pub fn p1(data: std.ArrayList([]?u8)) usize {
    var total: usize = 0;
    for (data.items) |barcode| {
        for (1..barcode.len + 1) |length| {
            if (can_match(length, barcode)) {
                total += length;
                break;
            }
        }
    }
    return total;
}

pub fn p2(allocator: std.mem.Allocator, data: std.ArrayList([]?u8)) !usize {
    var barcode = data.items[0];
    for (data.items[1..]) |item| {
        barcode = try std.mem.concat(allocator, ?u8, &.{ barcode, item });
    }
    for (1..barcode.len) |length| {
        if (can_match(length, barcode)) {
            return length;
        }
    }
    return 0;
}

pub fn parse_barcode(allocator: std.mem.Allocator, string: []const u8) !Barcode {
    var barcode: Barcode = try allocator.alloc(?u8, string.len);
    for (string, 0..) |char, index| {
        if (char == '?') {
            barcode[index] = null;
        } else {
            barcode[index] = char;
        }
    }
    return barcode;
}

pub fn get_data(io: std.Io, allocator: std.mem.Allocator) !std.ArrayList([]?u8) {
    const content = try std.Io.Dir.cwd().readFileAlloc(io, "d4.txt", allocator, .unlimited);
    defer allocator.free(content);

    var lines = std.mem.tokenizeScalar(u8, content, '\n');

    var lines_storage: std.ArrayList([]?u8) = .empty;

    while (lines.next()) |line| {
        const barcode = try parse_barcode(allocator, line);
        try lines_storage.append(allocator, barcode);
    }
    return lines_storage;
}

pub fn can_match(length: usize, barcode: Barcode) bool {
    const nrem = barcode.len % length;
    const nrows = barcode.len / length;
    for (0..length) |col_idx| {
        var curchar: ?u8 = null;
        for (0..nrows) |row_idx| {
            const idx = row_idx * length + col_idx;
            const barchar = barcode[idx];
            if (barchar == null) {
                continue;
            } else if (curchar == null) {
                curchar = barchar;
            } else if (curchar != barchar) {
                return false;
            }
        }
        if ((col_idx >= nrem) or curchar == null) {
            continue;
        }
        const remindex = barcode.len - nrem + col_idx;

        if (barcode[remindex] orelse curchar != curchar) {
            return false;
        }
    }
    return true;
}
