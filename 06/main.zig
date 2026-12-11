///! Part 1 - Logic
///
/// 1. Figure out the outermost corners - the vertices with just 2 connections
/// 2. Do a BFS from all corners and last point to reach to would be the center
/// 
/// Basically with this code setup below, had to run multiple iterations 
/// until I found vertex 9 that had a single possible result. Feeding that as my 
/// input back into the equation narrowed down the possible candidates for 2026 :)
///
/// cat 06/input.txt | zig run 06/main.zig -- "1=(47,30)|2=(29,59)|3=(56,35)|9=(24,31)|2026"

const std = @import("std");
const Edges = std.AutoHashMapUnmanaged(u16, std.ArrayList(u16));

/// Creates a bidirectional connection between v1 and v2 
/// creating the underlying backing array as needed.
fn connect(alloc: std.mem.Allocator, edges: *Edges, v1: u16, v2: u16) !void {
    const forward = try edges.getOrPutValue(alloc, v1, .empty); 
    try forward.value_ptr.append(alloc, v2);

    const backward = try edges.getOrPutValue(alloc, v2, .empty); 
    try backward.value_ptr.append(alloc, v1);
}

/// Given a map of edges deterine the center point (square grid)
fn findCenter(alloc: std.mem.Allocator, edges: Edges) !u16 {
    // Ensures we don't visit vertices already visited, also doubles
    // down as a queue ensuring we visit in the order we discovered them
    var visited: std.AutoArrayHashMapUnmanaged(u16, void) = 
        try .initEnsureCapacity(alloc, edges.size);
    defer visited.deinit(alloc);

    // Start of by finding the 4 corners, ones with just 2 connected vertices
    var iter = edges.iterator();
    while (iter.next()) |entry| {
        if (entry.value_ptr.items.len == 2)
            _ = visited.getOrPutAssumeCapacity(entry.key_ptr.*);
        if (visited.count() == 4) break;
    }

    // Do a BFS traversal starting from the corner vertices
    var idx: usize = 0;
    while (idx < edges.size): (idx += 1) {
        const curr = visited.entries.get(idx).key;
        const conns = edges.get(curr) orelse unreachable;
        for (conns.items) |next| try visited.put(alloc, next, {});
    }

    return visited.entries.get(idx - 1).key;
}

/// Performs a BFS to determine the shortest distance to reach v2 from v1
fn distance(alloc: std.mem.Allocator, v1: u16, v2: u16, edges: Edges) !u16 {
    var visited: std.AutoArrayHashMapUnmanaged(u16, u16) = 
        try .init(alloc, &[_]u16{v1}, &[_]u16{0});
    defer visited.deinit(alloc);

    var idx: usize = 0;
    return while (true): (idx += 1) {
        const entry = visited.entries.get(idx);
        if (entry.key == v2) break entry.value;
        for (edges.get(entry.key).?.items) |next| {
            _ = try visited.getOrPutValue(alloc, next, entry.value + 1);
        }
    };
}

/// Returns a caller managed slice of coordinate points from given point
/// that have manhattan distance of D units.
fn atDistance(alloc: std.mem.Allocator, X: i16, Y: i16, dist: u16) ![]struct{i16, i16} {
    // For distance D units, we would have total 4D points 
    const points = try alloc.alloc(struct{i16, i16}, 4 * dist);
    const idist: i16 = @intCast(dist);
    var x = X - idist;
    var idx: usize = 0;
    while (idx < points.len and x <= X + idist): (x += 1) {
        const yd = idist - @as(i16, @intCast(@abs(X - x))); 
        points[idx] = .{x, Y - yd};
        idx += 1;
        if (yd > 0) {
            points[idx] = .{x, Y + yd};
            idx += 1;
        }
    }

    return points;
}

/// Returns the intersection of a variable number of args
fn intersect(comptime T: type, alloc: std.mem.Allocator, args: []const []const T) ![]T {
    if (args.len == 0) return error.EmptyArgs;

    // Count entries
    var hm: std.AutoHashMapUnmanaged(T, u16) = .empty;
    defer hm.deinit(alloc);
    for (args) |line| {
        for (line) |val| {
            const gop = try hm.getOrPutValue(alloc, val, 0);
            gop.value_ptr.* += 1;
        }
    }

    // Count elements appearing exactly args.len number of times
    var count: usize = 0;
    var iter1 = hm.valueIterator();
    while (iter1.next()) |val| { if (val.* == args.len) count += 1; }

    var result = try alloc.alloc(T, count);
    var iter2 = hm.iterator();
    var idx: usize = 0;
    while (iter2.next()) |entry| { 
        if (entry.value_ptr.* == args.len) {
            result[idx] = entry.key_ptr.*;
            idx += 1;
        }
    }

    return result;
}

pub fn main(init: std.process.Init) !void {
    const alloc = init.arena.allocator();

    const input: struct{[]struct{u16,i16,i16},u16} = blk: {
        var iter1 = init.minimal.args.iterate();
        _ = iter1.skip();
        const arg = iter1.next() orelse {
            try std.Io.File.stderr().writeStreamingAll(init.io, 
                "Usage: ./solution 'v1=(x1,y1)[|v2=(x2,y2)[|..]]|target'");
            return;
        };

        const splits = std.mem.cutScalarLast(u8, arg, '|') orelse 
            return error.InvalidArgs;

        const target = try std.fmt.parseUnsigned(u16, splits.@"1", 10);

        const count = std.mem.countScalar(u8, splits.@"0", '=');
        const coords = try alloc.alloc(struct{u16, i16, i16}, count);
        errdefer alloc.free(coords);

        // v1=(x1,y1)|v2=(x2,y2)|v3=(x3,y3)..
        var idx: usize = 0;
        var iter = std.mem.splitScalar(u8, splits.@"0", '|');
        while (iter.next()) |coord| : (idx += 1) {
            const coordSplits = std.mem.cutScalar(u8, coord, '=') 
                orelse return error.InvalidArgs;
            const v = try std.fmt.parseUnsigned(u16, coordSplits.@"0", 10);

            const xyWithComma = coordSplits.@"1"[1..coordSplits.@"1".len-1];
            const xy = std.mem.cutScalar(u8, xyWithComma, ',') 
                orelse return error.InvalidArgs;

            const x = try std.fmt.parseInt(i16, xy.@"0", 10);
            const y = try std.fmt.parseInt(i16, xy.@"1", 10);
            coords[idx] = .{v, x, y};
        }

        break :blk .{coords, target};
    };
    defer alloc.free(input.@"0");

    // Represent the connections as a hashmap: V1: [Va, Vb, Vc..]
    var edges: Edges = .empty;
    defer {
        var iter = edges.valueIterator();
        while(iter.next()) |al| al.deinit(alloc);
        edges.deinit(alloc);
    }

    // Read the input and create the bidirectional connections between vertices
    {
        var rbuf: [4096]u8 = undefined;
        var reader = std.Io.File.stdin().reader(init.io, &rbuf);     
        const stdin = &reader.interface;
        while (try stdin.takeDelimiter('\n')) |line| {
            const split = std.mem.cut(u8, line, "-") orelse unreachable;
            const v1 = try std.fmt.parseUnsigned(u16, split.@"0", 10);

            var valIter =std.mem.splitScalar(u8, split.@"1", ',');
            while (valIter.next()) |val| {
                const v2 = try std.fmt.parseUnsigned(u16, val, 10);
                try connect(alloc, &edges, v1, v2);
            }
        }
    }

    var buf: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buf);
    const stdout = &writer.interface;
    defer stdout.flush() catch {};

    const center = try findCenter(alloc, edges);
    try stdout.print("Part 1 => {d}\n", .{center});

    var slices: std.ArrayList([]struct { i16, i16 }) = .empty;
    defer {
        for (slices.items) |slice| alloc.free(slice);
        slices.deinit(alloc);
    }

    for (input.@"0") |coord| {
        const v, const x, const y = coord;
        const d = try distance(alloc, v, input.@"1", edges);
        const pts = try atDistance(alloc, x, y, d);
        try slices.append(alloc, pts);
    }

    const intersection = try intersect(struct{i16, i16}, alloc, slices.items);
    defer alloc.free(intersection);

    try stdout.print("Part 2 => {any}\n", .{intersection});
}
