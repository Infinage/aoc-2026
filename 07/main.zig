const std = @import("std");

const Key = [10:0]u8;
const Instructions = std.ArrayList(Instruction);
const InstrMap = std.AutoHashMapUnmanaged(Key, Instructions);
const VisitedMap = std.AutoHashMapUnmanaged(Key, void);

fn makeKey(str: []const u8) !Key {
    if (str.len > 10) return error.TooBig;
    var res: Key = @splat(0);
    @memcpy(res[0..str.len], str);
    return res;
}

fn keyLen(k: Key) usize {
    return std.mem.findScalar(u8, &k, 0) orelse k.len;
}

const Instruction = union(enum) {
    Location: struct{u32, u32},
    Between: struct{Key, Key},
    From: struct{Key, i32, i32},

    // Between = X = (A + B) /2
    // RevBetween => A = 2X - B
    // RevBetween => B = 2X - A
    RevBetween: struct{Key, Key},

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        switch (self) {
            .Location => |loc| try writer.print("[{}, {}]", loc),
            .Between => |bw| try writer.print("[{s} -> ? <- {s}]", bw),
            .RevBetween => |rbw| try writer.print("R[? -> {s} <- {s}]", rbw),
            .From => |from| try writer.print("{s} + ({}, {})", from),
        }
        
    }
};

/// Starting at curr key recursively solves and appends solution into instrs arraylist
fn backtrack(alloc: std.mem.Allocator, curr: Key, hm: InstrMap, 
    visited: *VisitedMap) !?usize {
    // Prevent cycles given we have rev mapping set up
    if (visited.contains(curr)) return null;
    try visited.putNoClobber(alloc, curr, {});
    defer _ = visited.remove(curr);

    // If instrs contains location pick that
    const instrs = hm.get(curr) orelse return null;
    const shortcut = for (instrs.items, 0..) |instr, idx| switch (instr) { 
        .Location => break idx, else => continue } else null;
    if (shortcut) |instr| return instr;

    var idx = instrs.items.len;
    const solution: ?Instruction = while (idx > 0) {
        idx -= 1;
        const instr = instrs.items[idx];
        switch (instr) {
            .Location => return idx,
            .From => |from| {
                const fIdx = try backtrack(alloc, from.@"0", hm, visited) orelse continue;
                const fromNode = hm.get(from.@"0").?.items[fIdx];
                const x = @as(i32, @intCast(fromNode.Location.@"0")) + from.@"1";
                const y = @as(i32, @intCast(fromNode.Location.@"1")) + from.@"2";
                break .{.Location = .{@intCast(x), @intCast(y)}};
            },
            inline .Between, .RevBetween => |bw| {
                const lIdx = try backtrack(alloc, bw.@"0", hm, visited) orelse continue;
                const rIdx = try backtrack(alloc, bw.@"1", hm, visited) orelse continue;
                const left = hm.get(bw.@"0").?.items[lIdx];
                const right = hm.get(bw.@"1").?.items[rIdx];
                const x, const y = blk: {
                    const lx, const ly = left.Location;
                    const rx, const ry = right.Location;
                    if (std.meta.activeTag(instr) == .Between) {
                        break :blk .{(lx + rx) / 2, (ly + ry) / 2};
                    } else {
                        break :blk .{(2 * lx) - rx, (2 * ly) - ry};
                    }
                };
                break .{.Location = .{x, y}};
            },
        }
    } else null;

    if (solution) |sol| try hm.getEntry(curr).?.value_ptr.append(alloc, sol);
    return if (solution == null) null else instrs.items.len; // we inserted at the end
}

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;

    var hm: InstrMap = .empty;
    defer {
        var iter = hm.valueIterator();
        while (iter.next()) |al| al.deinit(alloc);
        hm.deinit(alloc);
    }

    // Parse the input file into our HashMap rep
    {
        var buf: [4096]u8 = undefined;
        var reader = std.Io.File.stdin().reader(init.io, &buf);
        const stdin = &reader.interface;
        while (try stdin.takeDelimiter('\n')) |line| {
            const key = blk: {
                const pos = std.mem.findScalar(u8, line, ' ').?;
                break :blk try makeKey(line[0..pos]);
            };

            const val: Instruction = blk: {
                if (std.mem.find(u8, line, "at")) |pos| {
                    const split = std.mem.cutScalar(u8, line[pos+3..], ',').?;
                    const x = try std.fmt.parseInt(u32, split.@"0", 10); 
                    const y = try std.fmt.parseInt(u32, split.@"1", 10); 
                    break :blk .{.Location = .{x, y}};
                } 

                else if (std.mem.find(u8, line, "between")) |bwPos| {
                    const andPos = std.mem.findPosLinear(u8, line, bwPos+8, "and").?;
                    const x = try makeKey(line[bwPos+8..andPos-1]);
                    const y = try makeKey(line[andPos+4..]);
                    break :blk .{.Between = .{x, y}};
                } 

                else {
                    const region = line[keyLen(key)+4..];
                    const delta, const from = std.mem.cut(u8, region, " from ").?; 
                    const dxs, const dys = std.mem.cutScalar(u8, delta, ',').?;
                    const dx = try std.fmt.parseInt(i32, dxs, 10);
                    const dy = try std.fmt.parseInt(i32, dys, 10);
                    break :blk .{.From = .{try makeKey(from), dx, dy}};
                }
            };

            // Add mapping from input
            const gop = try hm.getOrPutValue(alloc, key, .empty);
            try gop.value_ptr.append(alloc, val);

            // Add inverse derived mapping from input
            switch (val) {
                .Location => continue,
                .RevBetween => unreachable,
                .From => |from| {
                    const rinstr = Instruction{.From = .{key, -from.@"1", -from.@"2"}};
                    const rGop = try hm.getOrPutValue(alloc, from.@"0", .empty);
                    try rGop.value_ptr.append(alloc, rinstr);
                },
                .Between => |bw| {
                    const rinstr0 = Instruction{.RevBetween = .{ key, bw.@"1" }};
                    const rGop0 = try hm.getOrPutValue(alloc, bw.@"0", .empty);
                    try rGop0.value_ptr.append(alloc, rinstr0);

                    const rinstr1 = Instruction{.RevBetween = .{ key, bw.@"0" }};
                    const rGop1 = try hm.getOrPutValue(alloc, bw.@"1", .empty);
                    try rGop1.value_ptr.append(alloc, rinstr1);
                },
            }
        }
    }

    var buf: [256]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buf);
    const stdout = &writer.interface;
    defer stdout.flush() catch {};

    var iter = init.minimal.args.iterate();
    _ = iter.skip();
    const arg = iter.next() orelse {
        try stdout.print("Usage: `./solution <key>`\n", .{});
        return;
    };

    var visited: VisitedMap = .empty;
    defer visited.deinit(alloc);

    const key = try makeKey(arg);
    const solIdx = try backtrack(alloc, key, hm, &visited) orelse {
        try debugFailure(alloc, key, hm, &visited, 10);
        return error.NoSolution;
    };
    try stdout.print("{any}\n", .{hm.get(key).?.items[solIdx].Location});
}

fn debugFailure(alloc: std.mem.Allocator, curr: Key, hm: InstrMap, 
    visited: *VisitedMap, depth: usize) !void {
    if (visited.contains(curr)) {
        std.log.warn("Key {s} => Cycle detected, skipping", .{curr}); 
        return;
    }
    try visited.putNoClobber(alloc, curr, {});
    defer _ = visited.remove(curr);

    const instrs = hm.get(curr) orelse {
        std.log.err("Key {s} not found, skipping", .{curr});
        return;
    };

    const shortcut = for (instrs.items) |instr| switch (instr) {
        .Location => break instr, else => continue } else null;
    if (shortcut) |sol| {
        std.log.info("Solution available: {s} => {f}", .{curr, sol});
        return;
    }

    for (instrs.items) |instr| {
        std.log.debug("Parsing: {s} => {f}", .{curr, instr});
        if (depth == 0) continue;
        switch (instr) {
            .Location => unreachable,
            .From => |from| try debugFailure(alloc, from.@"0", hm, visited, depth - 1),
            inline .Between, .RevBetween => |bw| {
                try debugFailure(alloc, bw.@"0", hm, visited, depth - 1);
                try debugFailure(alloc, bw.@"1", hm, visited, depth - 1);
            }
        }
    }
}
