/* Satu program untuk php dan php-fpm, supaya data ICU dan pustakanya tidak tersimpan dua kali. Yang dijalankan ditentukan nama panggilannya. */
#include <string.h>

int main_cli(int argc, char *argv[]);
int main_fpm(int argc, char *argv[]);

int main(int argc, char *argv[])
{
	const char *nama = strrchr(argv[0], '/');

	nama = nama ? nama + 1 : argv[0];
	return strncmp(nama, "php-fpm", 7) ? main_cli(argc, argv) : main_fpm(argc, argv);
}
