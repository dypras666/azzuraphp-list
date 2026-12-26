# Tambalan kecil untuk PHP 8.3 sampai 8.6: OPcache ikut di dalam biner, dan ekstensi bisa dilepas lewat php.ini (azzura.tanpa). Sisanya supaya
# php -a dan redis tetap jalan di dalam satu program. Pakai: python3 -I tambal.py <folder sumber>
import os, re, sys
d = sys.argv[1]
def ganti(f, lama, baru):
    s = open(f'{d}/{f}').read()
    if s.count(lama) != 1: raise SystemExit(f'{f}: {s.count(lama)} tempat cocok untuk {lama!r}, seharusnya satu')
    open(f'{d}/{f}', 'w').write(s.replace(lama, baru))
# Sejak PHP 8.5, OPcache memang selalu ikut di dalam programnya.
if 'ext_shared=yes' in open(f'{d}/ext/opcache/config.m4').read():
    s = open(f'{d}/ext/opcache/config.m4').read()
    s, n = re.subn(r'ext_shared=yes', 'ext_shared=no', s)
    m = 0
    if '[$ext_shared],,' not in s: s, m = re.subn(r'(\$ZEND_JIT_SRC,\n\t)shared,,', r'\1no,,', s)
    if n != 1 or ('[$ext_shared],,' not in s and m != 1): raise SystemExit(f'config.m4 opcache berubah ({n}, {m})')
    open(f'{d}/ext/opcache/config.m4', 'w').write(s)
    # Modul "Zend OPcache" didaftarkan oleh zend_extension-nya sendiri, jadi di daftar ekstensi bawaan ia kosong.
    open(f'{d}/ext/opcache/php_opcache.h', 'w').write('#ifndef PHP_OPCACHE_H\n#define PHP_OPCACHE_H\n#define phpext_opcache_ptr NULL\n#endif\n')
    ganti('main/main.c', '\tphp_ini_register_extensions();\n', '\tphp_ini_register_extensions();\n\t{\n\t\textern zend_extension zend_extension_entry;\n\t\tzend_register_extension(&zend_extension_entry, NULL);\n\t}\n')
    if '#include "zend_extensions.h"' not in open(f'{d}/main/main.c').read(): raise SystemExit('main.c tidak menyertakan zend_extensions.h')
elif not re.search(r'\]\),\n  \[no\],,\n', open(f'{d}/ext/opcache/config.m4').read()): raise SystemExit('config.m4 opcache berubah')
# Yang boleh dilepas hanya nama di lepas.txt, karena semuanya sudah dicoba uji.sh. PHP yang kehilangan ekstensi intinya jatuh, bukan memberi galat.
boleh = ' '.join(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'lepas.txt')).read().split())
ganti('main/internal_functions.c.in', '#include "php_main.h"\n', '#include "php_main.h"\n#include "php_ini.h"\n#include "zend_system_id.h"\n')
ganti('main/internal_functions.c.in', 'PHPAPI int php_register_internal_extensions(void)\n{\n\treturn php_register_extensions(php_builtin_extensions, EXTCOUNT);\n', '''static bool azzura_ada(const char *daftar, const char *nama)
{
	for (const char *p = daftar; *p; p += strcspn(p, ", "), p += strspn(p, ", ")) {
		if (strcspn(p, ", ") == strlen(nama) && !strncasecmp(p, nama, strlen(nama))) {
			return true;
		}
	}
	return false;
}

/* Ekstensi dilepas kalau namanya diminta dan boleh dilepas, atau kalau ekstensi yang dibutuhkannya dilepas. */
static bool azzura_lepas(const char *nama, const char *tanpa)
{
	if (azzura_ada(tanpa, nama) && azzura_ada("BOLEH", nama)) {
		return true;
	}
	for (size_t i = 0; i < EXTCOUNT; i++) {
		const zend_module_entry *m = php_builtin_extensions[i];
		for (const zend_module_dep *d = m && !strcasecmp(m->name, nama) ? m->deps : NULL; d && d->name; d++) {
			if (d->type == MODULE_DEP_REQUIRED && azzura_lepas(d->name, tanpa)) {
				return true;
			}
		}
	}
	return false;
}

PHPAPI int php_register_internal_extensions(void)
{
	char *tanpa = NULL;

	/* azzura.tanpa di php.ini berisi nama ekstensi yang dilepas, dipisah koma atau spasi. Yang dilepas tidak memakai RAM sama sekali. */
	if (cfg_get_string("azzura.tanpa", &tanpa) == FAILURE || !tanpa || !*tanpa) {
		return php_register_extensions(php_builtin_extensions, EXTCOUNT);
	}
	/* Skrip di opcache.file_cache merujuk fungsi bawaan menurut letaknya, jadi simpanannya tidak boleh dipakai lagi kalau isian ini berubah. */
	zend_add_system_entropy("azzura", "tanpa", tanpa, strlen(tanpa));
	for (size_t i = 0; i < EXTCOUNT; i++) {
		if (php_builtin_extensions[i] && !azzura_lepas(php_builtin_extensions[i]->name, tanpa) && zend_register_internal_module(php_builtin_extensions[i]) == NULL) {
			return FAILURE;
		}
	}
	return SUCCESS;
'''.replace('BOLEH', boleh))
# Biasanya readline mencari fungsi ini di daftar simbol programnya. Program ini tidak punya daftar itu, dan fungsinya selalu ada.
ganti('ext/readline/readline_cli.c', 'dlsym(RTLD_DEFAULT, "php_cli_get_shell_callbacks")', 'php_cli_get_shell_callbacks')
# redis mencari LZF bawaannya di folder yang salah kalau dibangun di dalam PHP.
ganti('ext/redis/config.m4', 'PHP_ADD_INCLUDE(liblzf)', 'PHP_ADD_INCLUDE($abs_srcdir/ext/redis/liblzf)')
# Dua cacat msgpack 3.0.1 yang belum ada rilis perbaikannya. Yang pertama menulis di luar memorinya, jadi angka pecahan yang dikemas lewat kelas
# MessagePack bisa berubah. Yang kedua menukar objek kalau yang dikemas puluhan ribu. Perbaikannya dari PR 193 dan 192 di msgpack/msgpack-php, dan
# lisensinya sama dengan msgpack (bangun/lisensi-msgpack.txt).
ganti('ext/msgpack/msgpack_class.c', '    zend_object object;\n    zend_bool force_f32;\n', '    zend_bool force_f32;\n    zend_object object;\n')
ganti('ext/msgpack/php_msgpack.h', '        void *var_hash;\n', '        void *var_hash;\n        void *var_keep;\n')
ganti('ext/msgpack/msgpack.c', '    msgpack_globals->serialize.var_hash = NULL;\n', '    msgpack_globals->serialize.var_hash = NULL;\n    msgpack_globals->serialize.var_keep = NULL;\n')
ganti('ext/msgpack/msgpack_pack.c', '''    if ((Z_TYPE_P(var_noref) == IS_OBJECT) && Z_OBJCE_P(var_noref)) {
        p = zend_print_long_to_buf(
                id + sizeof(id) - 1,
                (((size_t)Z_OBJCE_P(var_noref) << 5)
                 | ((size_t)Z_OBJCE_P(var_noref) >> (sizeof(long) * 8 - 5))) + (long)Z_OBJ_HANDLE_P(var_noref));
''', '''    if (Z_TYPE_P(var_noref) == IS_OBJECT) {
        /* objek dikenali dari alamatnya, dan huruf o membedakannya dari kunci array yang hanya angka */
        p = zend_print_ulong_to_buf(id + sizeof(id) - 1, (zend_ulong)(uintptr_t)Z_OBJ_P(var_noref));
        *--p = 'o';
''')
ganti('ext/msgpack/msgpack_pack.c', '''    zend_hash_str_add(var_hash, p, len, &zv);

    return 1;
''', '''    zend_hash_str_add(var_hash, p, len, &zv);

    if (Z_TYPE_P(var_noref) == IS_OBJECT) {
        /* objeknya ditahan sampai selesai, supaya alamatnya tidak dipakai objek lain */
        ZVAL_OBJ(&zv, Z_OBJ_P(var_noref));
        Z_ADDREF(zv);
        zend_hash_next_index_insert(MSGPACK_G(serialize).var_keep, &zv);
    }

    return 1;
''')
ganti('ext/msgpack/msgpack_pack.c', '''        MSGPACK_G(serialize).var_hash = *var_hash_ptr;
    }
''', '''        MSGPACK_G(serialize).var_hash = *var_hash_ptr;
        ALLOC_HASHTABLE(MSGPACK_G(serialize).var_keep);
        zend_hash_init(MSGPACK_G(serialize).var_keep, 10, NULL, ZVAL_PTR_DTOR, 0);
    }
''')
ganti('ext/msgpack/msgpack_pack.c', '''        FREE_HASHTABLE(*var_hash_ptr);
''', '''        FREE_HASHTABLE(*var_hash_ptr);
        /* destruktor objek yang ditahan boleh ikut mengemas, jadi daftarnya dilepas dari variabel bersama lebih dulu */
        HashTable *var_keep = MSGPACK_G(serialize).var_keep;
        MSGPACK_G(serialize).var_keep = NULL;
        zend_hash_destroy(var_keep);
        FREE_HASHTABLE(var_keep);
''')
# Permintaan yang mati di tengah mengemas atau membuka, misalnya karena galat di __serialize atau max_execution_time, tidak sempat menutup daftarnya dan
# mengembalikan setelan yang ditukar kelas MessagePack, jadi keduanya dikembalikan sebelum dan sesudah tiap permintaan. Yang sesudah itu menjaga sesi
# yang disimpan dengan msgpack: sesi dibuka sebelum RINIT msgpack, dan ditulis sesudah RSHUTDOWN-nya.
ganti('ext/msgpack/msgpack.c', 'static ZEND_MSHUTDOWN_FUNCTION(msgpack) /* {{{ */ {\n', '''static ZEND_RINIT_FUNCTION(msgpack) {
    memset(&MSGPACK_G(serialize), 0, sizeof(MSGPACK_G(serialize)));
    MSGPACK_G(error_display) = zend_ini_parse_bool(zend_ini_str(ZEND_STRL("msgpack.error_display"), 0));
    MSGPACK_G(php_only) = zend_ini_parse_bool(zend_ini_str(ZEND_STRL("msgpack.php_only"), 0));
    MSGPACK_G(assoc) = zend_ini_parse_bool(zend_ini_str(ZEND_STRL("msgpack.assoc"), 0));
    MSGPACK_G(force_f32) = zend_ini_parse_bool(zend_ini_str(ZEND_STRL("msgpack.force_f32"), 0));

    return SUCCESS;
}

static ZEND_RSHUTDOWN_FUNCTION(msgpack) {
    return ZEND_RINIT(msgpack)(type, module_number);
}

static ZEND_MSHUTDOWN_FUNCTION(msgpack) /* {{{ */ {
''')
ganti('ext/msgpack/msgpack.c', '    ZEND_MSHUTDOWN(msgpack),\n    NULL,\n    NULL,\n', '    ZEND_MSHUTDOWN(msgpack),\n    ZEND_RINIT(msgpack),\n    ZEND_RSHUTDOWN(msgpack),\n')
print('ditambal', d)
