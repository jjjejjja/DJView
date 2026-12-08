#ifndef DJVU_BRIDGE_H
#define DJVU_BRIDGE_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct DjVuBridge DjVuBridge;

/// Открывает DjVu-документ. Возвращает NULL при ошибке и заполняет error.
DjVuBridge *djvu_bridge_open(const char *utf8_path, char *error, size_t error_size);

/// Освобождает документ и контекст декодера.
void djvu_bridge_close(DjVuBridge *bridge);

/// Количество страниц (0, если документ не открыт).
int32_t djvu_bridge_page_count(DjVuBridge *bridge);

/// Размер страницы в пикселях с учётом поворота. 1 — успех, 0 — ошибка.
int djvu_bridge_page_size(DjVuBridge *bridge,
                          int32_t page,
                          int32_t *width,
                          int32_t *height,
                          int32_t *dpi);

/// Рендер всей страницы в RGBA8888 (порядок байт R, G, B, X, сверху вниз).
/// width/height <= 0 означают «в натуральную величину».
int djvu_bridge_render_rgba(DjVuBridge *bridge,
                            int32_t page,
                            int32_t width,
                            int32_t height,
                            uint8_t *buffer,
                            size_t buffer_size,
                            int32_t *out_width,
                            int32_t *out_height);

/// Рендер прямоугольника страницы (координаты в пикселях исходной страницы).
/// scale 1.0 соответствует натуральному размеру, 0.5 — половине.
/// Позволяет рендерить половину скана-разворота без склейки целой страницы.
int djvu_bridge_render_rect(DjVuBridge *bridge,
                            int32_t page,
                            double scale,
                            int32_t crop_x,
                            int32_t crop_y,
                            int32_t crop_width,
                            int32_t crop_height,
                            uint8_t *buffer,
                            size_t buffer_size,
                            int32_t *out_width,
                            int32_t *out_height);

/// Последняя ошибка в виде UTF-8 строки.
const char *djvu_bridge_error(DjVuBridge *bridge);

#ifdef __cplusplus
}
#endif

#endif /* DJVU_BRIDGE_H */
