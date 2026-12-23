#!/usr/bin/env bash

# Printing the result of a background ping
print_result() {
    if wait "$2"; then
        echo -e "${C_GREEN}$1 connectivity OK${C_RST}"
    else
        echo -e "${C_RED}$1 connectivity FAIL${C_RST}"
    fi
}

# Running IPv4 and IPv6 connectivity checks in parallel with a short timeout
ping -c 1 -W 2 1.1.1.1 &> /dev/null &
IPV4_PID=$!
ping -c 1 -W 2 2606:4700:4700::1111 &> /dev/null &
IPV6_PID=$!

print_result IPv4 "$IPV4_PID"
print_result IPv6 "$IPV6_PID"
