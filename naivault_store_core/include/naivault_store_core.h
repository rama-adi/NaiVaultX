#ifndef NAIVAULT_STORE_CORE_H
#define NAIVAULT_STORE_CORE_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
  NAIVAULT_LOCK_MODE_OPEN = 0,
  NAIVAULT_LOCK_MODE_MASTER_PASSWORD = 1
};

typedef struct VaultHandle VaultHandle;

VaultHandle *naivault_store_create(const char *sqlite_path,
                                   int lock_mode,
                                   const char *master_password,
                                   char **error_out);

VaultHandle *naivault_store_unlock(const char *sqlite_path,
                                   const char *master_password,
                                   char **error_out);

char *naivault_store_insert_image(VaultHandle *handle,
                                  const char *image_id,
                                  const char *metadata_json,
                                  const char *image_type,
                                  const unsigned char *image_bytes,
                                  size_t image_len,
                                  const unsigned char *thumbnail_bytes,
                                  size_t thumbnail_len,
                                  int64_t created_at,
                                  char **error_out);

bool naivault_store_delete_image(VaultHandle *handle,
                                 const char *image_id,
                                 char **error_out);

char *naivault_store_add_category(VaultHandle *handle,
                                  const char *title,
                                  char **error_out);

bool naivault_store_assign_image_to_category(VaultHandle *handle,
                                             const char *image_id,
                                             const char *category_id,
                                             char **error_out);

bool naivault_store_delete_category(VaultHandle *handle,
                                    const char *category_id,
                                    char **error_out);

char *naivault_store_load_thumbnails(VaultHandle *handle,
                                     size_t limit,
                                     size_t offset,
                                     char **error_out);

char *naivault_store_load_thumbnails_by_category_id(VaultHandle *handle,
                                                    const char *category_id,
                                                    size_t limit,
                                                    size_t offset,
                                                    char **error_out);

char *naivault_store_load_categories(VaultHandle *handle, char **error_out);

char *naivault_store_load_captions(VaultHandle *handle, char **error_out);

char *naivault_store_load_full_image(VaultHandle *handle,
                                     const char *image_id,
                                     char **error_out);

bool naivault_store_load_full_image_bytes(VaultHandle *handle,
                                          const char *image_id,
                                          char **image_type_out,
                                          unsigned char **image_bytes_out,
                                          size_t *image_len_out,
                                          int64_t *created_at_out,
                                          char **error_out);

void naivault_store_close(VaultHandle *handle);
void naivault_string_free(char *value);
void naivault_bytes_free(unsigned char *value, size_t len);

#ifdef __cplusplus
}
#endif

#endif
