# Aturan tambahan untuk Makefile PHP: satu program berisi php dan php-fpm. Dipakai oleh php.sh.

# LTO tidak mendukung variabel yang memegang register prosesor, jadi dua berkas ini dikompilasi biasa.
Zend/zend_execute.lo ext/opcache/jit/zend_jit_vm_helpers.lo: override PROF_FLAGS += -fno-lto

# Hanya dua nama ini yang sama di php dan php-fpm.
sapi/cli/php_cli.lo sapi/cli/php_cli_main.lo: override EXTRA_CFLAGS += -Dmain=main_cli
sapi/fpm/fpm/fpm_main.lo: override EXTRA_CFLAGS += -Dmain=main_fpm -Dzif_apache_request_headers=zif_apache_request_headers_fpm

ISI = $(PHP_GLOBAL_OBJS) $(PHP_BINARY_OBJS) $(PHP_CLI_OBJS) $(PHP_FASTCGI_OBJS) $(PHP_FPM_OBJS)

azzura/php: $(ISI) azzura/utama.c
	$(CC) $(CFLAGS_CLEAN) $(LDFLAGS) $(ISI:.lo=.o) azzura/utama.c -Wl,-Bstatic -Wl,--start-group $(PUSTAKA) -Wl,--end-group -Wl,-Bdynamic -lm -o $@
