#!/usr/bin/env bash

# Poise - Memory Inspector
# Reads memory statistics directly from /proc/meminfo.

poise_memory_report() {

    local mem_total
    local mem_free
    local mem_available
    local buffers
    local cached
    local swap_total
    local swap_free

    # Ensure kernel memory information is accessible.
    if [[ ! -r /proc/meminfo ]]; then
        printf "Error: Cannot read /proc/meminfo\n" >&2
        return 1
    fi

    # Extract memory statistics.
    local stats

    stats=$(awk '
        $1 == "MemTotal:"     { total = $2 }
        $1 == "MemFree:"      { free = $2 }
        $1 == "MemAvailable:" { available = $2 }
        $1 == "Buffers:"      { buffers = $2 }
        $1 == "Cached:"       { cached = $2 }
        $1 == "SwapTotal:"    { swap_total = $2 }
        $1 == "SwapFree:"     { swap_free = $2 }

        END {
            if (total == "" || available == "") {
                exit 1
            }

            printf "%d %d %d %d %d %d %d\n", \
                total, free, available, buffers, cached, \
                swap_total, swap_free
        }
    ' /proc/meminfo) || {
        printf "Error: Failed to extract memory statistics\n" >&2
        return 1
    }

    read -r \
        mem_total \
        mem_free \
        mem_available \
        buffers \
        cached \
        swap_total \
        swap_free <<< "$stats"

    # Display memory information.
    awk \
        -v total="$mem_total" \
        -v free="$mem_free" \
        -v available="$mem_available" \
        -v buffers="$buffers" \
        -v cached="$cached" \
        -v swap_total="$swap_total" \
        -v swap_free="$swap_free" '

        function human(kb) {
            if (kb >= 1048576)
                return sprintf("%.2f GiB", kb / 1048576)

            if (kb >= 1024)
                return sprintf("%.2f MiB", kb / 1024)

            return sprintf("%.0f KiB", kb)
        }

        BEGIN {

            if (total <= 0 || swap_free > swap_total) {
                print "Error: Invalid memory statistics"
                exit 1
            }

            used = total - available
            swap_used = swap_total - swap_free

            if (used < 0)
                used = 0

            percentage = (used / total) * 100

            printf "\n"
            printf "       POISE - MEMORY REPORT\n"
            printf "--------------------------------\n"

            printf "Physical Memory\n"
            printf "  Total:       %s\n", human(total)
            printf "  Free:        %s\n", human(free)
            printf "  Available:   %s\n", human(available)
            printf "  Estimated:   %s (%.1f%%)\n", \
                human(used), percentage

            printf "\n"
            printf "Memory Cache\n"
            printf "  Buffers:     %s\n", human(buffers)
            printf "  Cached:      %s\n", human(cached)

            printf "\n"
            printf "Swap Memory\n"
            printf "  Total:       %s\n", human(swap_total)
            printf "  Used:        %s\n", human(swap_used)
            printf "  Free:        %s\n", human(swap_free)

            printf "--------------------------------\n\n"
        }
    '
}
