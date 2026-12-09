const std = @import("std");
const proc = std.process;

// solution for 2026-02
pub fn main(init: proc.Init) !void {
    const io = init.io;
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();

    const in = "input.txt";
    var blk: [4096]u8 = undefined;
    const instructions = try read_file_bytes(in, io, &blk, arena.allocator());

    const pattern = "roygbv";
    const lookup = comptime create_lookup(pattern);

    var dist: usize = 0;
    var inst: usize = 0;
    for (instructions) |char| {
        if (char == '\n') continue;

        const current = dist % pattern.len;
        const target = index_of(char);
        dist += lookup[current][target];
        inst += 1;
    }

    std.debug.print("Instructions: {}\nDistance: {}\n", .{ inst, dist });
}

fn index_of(c: u8) usize {
    return switch (c) {
        'r' => 0,
        'o' => 1,
        'y' => 2,
        'g' => 3,
        'b' => 4,
        'v' => 5,
        else => unreachable,
    };
}

fn create_lookup(comptime seq: []const u8) [seq.len][seq.len]usize {
    const L = seq.len;
    var lookup: [L][L]usize = undefined;
    for (0..L) |current| {
        for (0..L) |target| {
            lookup[current][target] = for (1..(seq.len + 1)) |i| {
                if ((i + current) % seq.len == target) break i;
            } else seq.len;
        }
    }
    return lookup;
}

//*============================================================================*
/// Read a file's bytes into an allocated buffer
///
/// - `path`: the file path
/// - `io`: should be `init.io`
/// - `blk`: buffer block for buffered i/o - CONTENTS WILL BE OVERWRITTEN
/// - `a`: allocator for the returned buffer (arena recommended)
///
/// Returns the file contents as an array of bytes, which MUST be freed by the
/// caller
//*============================================================================*
fn read_file_bytes(
    path: []const u8,
    io: std.Io,
    blk: []u8,
    a: std.mem.Allocator,
) ![]const u8 {
    const cwd = std.Io.Dir.cwd();
    const file = try cwd.openFile(io, path, .{ .mode = .read_only });
    defer file.close(io);

    // get the file's size in bytes
    const f_size = try file.length(io);
    std.debug.print("File {s}: {} bytes\n", .{ path, f_size });

    // local buffer for buffered i/o
    var fr = file.reader(io, blk);

    const contents = try a.alloc(u8, f_size);
    try fr.interface.readSliceAll(contents);

    return contents;
}
