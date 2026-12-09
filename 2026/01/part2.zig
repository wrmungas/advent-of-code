const std = @import("std");

const Arena = std.heap.ArenaAllocator;
const File = std.Io.File;

const Freq_Pair = struct { key: i32, freq: u32 };

const BUF_SIZE = 4096;

/// Solves problem:
/// - read a list of integers from a file (input.txt)
/// - find the 3 most commonly occurring integers
/// - report their sum
pub fn main(init: std.process.Init) !void {
    const io = init.io;

    const gpa = init.gpa;
    const arena = init.arena.allocator();

    const ints: []i32 = try read_int_array("input.txt", io, gpa, arena);

    const pairs: []Freq_Pair = try arena.alloc(Freq_Pair, ints.len);
    var count: usize = 0;

    for (ints) |key| {
        bump(pairs, &count, key);
    }

    const strs = [3][]const u8{ "First", "Second", "Third" };
    var product: i64 = 1;

    for (0..3) |i| {
        const idx = count - 3 + i;
        const key = pairs[idx].key;
        const freq = pairs[idx].freq;
        std.debug.print("{s}: {} [{}]\n", .{ strs[i], key, freq });
        product *= key;
    }

    std.debug.print("Product: {}\n", .{product});
}

// Allocate an array of integers from an open file
fn read_int_array(
    path: []const u8,
    io: std.Io,
    tmp: std.mem.Allocator,
    perm: std.mem.Allocator,
) ![]i32 {
    const cwd = std.Io.Dir.cwd();
    const file = try cwd.openFile(io, path, .{ .mode = .read_only });
    defer file.close(io);

    // get the file's size in bytes
    const f_len = try file.length(io);
    std.debug.print("File {s}: {} bytes\n", .{ path, f_len });

    // allocate small buffer for buffered i/o
    var buf: [BUF_SIZE]u8 = undefined;
    var fr = file.reader(io, &buf);

    // allocate destination buffer for the file contents
    const contents = try tmp.alloc(u8, f_len);
    defer tmp.free(contents);

    // read the file contents
    try fr.interface.readSliceAll(contents);

    // count the number of lines
    var line_count: usize = 0;
    for (contents) |char| {
        if (char == '\n') line_count += 1;
    }

    // allocate an int array
    const ints = try perm.alloc(i32, line_count);

    // parse each line as an int and insert into the array
    var fpos: usize = 0;
    var fails: usize = 0;
    for (0..line_count) |i| {
        const start = fpos;
        while (fpos < contents.len and contents[fpos] != '\n') {
            fpos += 1;
        }
        const str = contents[start..fpos];

        ints[i] = std.fmt.parseInt(i32, str, 10) catch err: {
            fails += 1;
            std.debug.print("{}: Failed to read '{s}' to int\n", .{ i, str });
            break :err 0;
        };

        fpos = fpos + 1;
        if (fpos >= contents.len) break; // just in case
    }

    if (fails > 0) std.debug.print("{} read failures\n", .{fails});

    return ints;
}

fn bump(pairs: []Freq_Pair, count: *usize, val: i32) void {
    var i: usize = 0;
    while (i < count.*) : (i += 1) {
        if (pairs[i].key == val) break;
    }
    // initialize a new element
    if (i == count.*) {
        pairs[i] = .{ .key = val, .freq = 0 };
        count.* += 1;
    }
    pairs[i].freq += 1; // bump the element's frequency

    // 'bubble' so that most frequent values stay near the beginning
    while (i > 0 and pairs[i - 1].freq < pairs[i].freq) : (i -= 1) {
        const tmp = pairs[i - 1];
        pairs[i - 1] = pairs[i];
        pairs[i] = tmp;
    }
}
