const std = @import("std");
const mem = std.mem;
const process = std.process;
const posix = std.posix;
const sys = std.os.linux;

pub fn main() !void {
    var args = process.args();
    const exec_name = args.next().?;
    const pid_str = args.next();
    const addr_str = args.next();
    const new_string_val = args.next();

    if (pid_str == null or addr_str == null or new_string_val == null) {
        std.debug.print("Usage: {s} <pid> <address_hex> <new_string>\n", .{exec_name});
        return;
    }

    const pid = try std.fmt.parseInt(sys.pid_t, pid_str.?, 10);

    if (invalid_hex_string(addr_str.?)) {
        std.debug.print("Error: Expected hex address in format 0x[0-9a-f]+, got: {s}\n", .{addr_str.?});
        return error.InvalidAddress;
    }
    const address_value = try std.fmt.parseInt(usize, addr_str.?, 0);
    const remote_address: [*]u8 = @ptrFromInt(address_value);

    // Get the bytes of the new string (null-terminated)
    const new_bytes = new_string_val.?;

    // Define iovecs for local and remote memory
    const local_iov = [_]posix.iovec_const{
        .{ .base = @constCast(new_bytes.ptr), .len = new_bytes.len },
    };
    const remote_iov = [_]posix.iovec_const{
        .{ .base = @constCast(remote_address), .len = new_bytes.len },
    };

    std.debug.print("Attempting to write '{s}' ({d} bytes) to PID {d} at address {x}\n", .{ new_bytes, new_bytes.len, pid, address_value });

    // Call process_vm_writev
    const bytes_written = sys.process_vm_writev(
        pid,
        &local_iov,
        &remote_iov,
        0,
    );

    if (bytes_written == new_bytes.len) {
        std.debug.print("Successfully wrote {d} bytes.\n", .{bytes_written});
    } else {
        std.debug.print("Partially wrote {d} bytes.\n", .{bytes_written});
    }
}

fn invalid_hex_string(s: []const u8) bool {
    if (!mem.startsWith(u8, s, "0x")) {
        return true;
    }

    for (s[2..]) |c| {
        if (!('0' <= c and c <= '9') and !('a' <= c and c <= 'f')) {
            return true;
        }
    }

    return false;
}
