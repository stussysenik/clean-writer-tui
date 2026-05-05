#include <moonbit.h>
#include <termios.h>
#include <unistd.h>
#include <sys/ioctl.h>
#include <signal.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>

static struct termios original_termios;
static int raw_mode_enabled = 0;

MOONBIT_FFI_EXPORT
int moonbit_terminal_enable_raw_mode(void) {
    if (raw_mode_enabled) return 0;
    if (tcgetattr(STDIN_FILENO, &original_termios) == -1) return -1;

    struct termios raw = original_termios;
    raw.c_iflag &= ~(BRKINT | ICRNL | INPCK | ISTRIP | IXON);
    raw.c_oflag &= ~(OPOST);
    raw.c_cflag |= (CS8);
    raw.c_lflag &= ~(ECHO | ICANON | IEXTEN | ISIG);
    raw.c_cc[VMIN] = 0;
    raw.c_cc[VTIME] = 1;

    if (tcsetattr(STDIN_FILENO, TCSAFLUSH, &raw) == -1) return -1;
    raw_mode_enabled = 1;
    return 0;
}

MOONBIT_FFI_EXPORT
void moonbit_terminal_disable_raw_mode(void) {
    if (!raw_mode_enabled) return;
    tcsetattr(STDIN_FILENO, TCSAFLUSH, &original_termios);
    raw_mode_enabled = 0;
}

MOONBIT_FFI_EXPORT
int moonbit_terminal_read_byte(void) {
    unsigned char c;
    int n = read(STDIN_FILENO, &c, 1);
    if (n <= 0) return -1;
    return (int)c;
}

MOONBIT_FFI_EXPORT
void moonbit_terminal_write_bytes(moonbit_bytes_t bytes) {
    int len = Moonbit_array_length(bytes);
    if (write(STDOUT_FILENO, bytes, len) < 0) { /* ignore */ }
}

MOONBIT_FFI_EXPORT
void moonbit_terminal_flush(void) {
    fflush(stdout);
}

MOONBIT_FFI_EXPORT
int moonbit_terminal_get_size(void) {
    struct winsize ws;
    if (ioctl(STDOUT_FILENO, TIOCGWINSZ, &ws) == -1) return 0;
    return (ws.ws_col << 16) | ws.ws_row;
}
