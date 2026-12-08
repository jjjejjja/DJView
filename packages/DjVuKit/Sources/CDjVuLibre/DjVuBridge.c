#include "DjVuBridge.h"
#include "ddjvuapi.h"

#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct DjVuBridge {
    ddjvu_context_t *context;
    ddjvu_document_t *document;
    ddjvu_format_t *format;
    char error[512];
};

static void bridge_clear_error(DjVuBridge *bridge) {
    if (bridge) {
        bridge->error[0] = '\0';
    }
}

static void bridge_set_error(DjVuBridge *bridge, const char *message) {
    if (!bridge) {
        return;
    }
    if (message && message[0] != '\0') {
        snprintf(bridge->error, sizeof(bridge->error), "%s", message);
    }
}

static void bridge_capture_message(DjVuBridge *bridge, const ddjvu_message_t *message) {
    if (!message) {
        return;
    }
    if (message->m_any.tag == DDJVU_ERROR && message->m_error.message) {
        bridge_set_error(bridge, message->m_error.message);
    }
}

/// Крутит очередь сообщений, пока job не завершится. Возвращает 1 при успехе.
static int bridge_wait_job(DjVuBridge *bridge, ddjvu_job_t *job) {
    for (;;) {
        ddjvu_status_t status = ddjvu_job_status(job);
        if (status >= DDJVU_JOB_OK) {
            return status == DDJVU_JOB_OK;
        }

        const ddjvu_message_t *message = ddjvu_message_wait(bridge->context);
        if (!message) {
            if (bridge->error[0] == '\0') {
                bridge_set_error(bridge, "Декодер DjVu не прислал сообщений");
            }
            return 0;
        }

        bridge_capture_message(bridge, message);
        ddjvu_message_pop(bridge->context);
    }
}

DjVuBridge *djvu_bridge_open(const char *utf8_path, char *error, size_t error_size) {
    if (error && error_size > 0) {
        error[0] = '\0';
    }

    DjVuBridge *bridge = calloc(1, sizeof(DjVuBridge));
    if (!bridge) {
        if (error && error_size > 0) {
            snprintf(error, error_size, "Не хватило памяти для движка DjVu");
        }
        return NULL;
    }

    bridge->context = ddjvu_context_create("DJView");
    if (!bridge->context) {
        bridge_set_error(bridge, "Не удалось создать контекст DjVu");
        goto fail;
    }

    bridge->document = ddjvu_document_create_by_filename_utf8(bridge->context, utf8_path, 1);
    if (!bridge->document) {
        bridge_set_error(bridge, "Не удалось открыть файл DjVu");
        goto fail;
    }

    if (!bridge_wait_job(bridge, ddjvu_document_job(bridge->document))) {
        if (bridge->error[0] == '\0') {
            bridge_set_error(bridge, "Документ DjVu повреждён или не читается");
        }
        goto fail;
    }

    ddjvu_document_type_t type = ddjvu_document_get_type(bridge->document);
    if (type == DDJVU_DOCTYPE_INDIRECT || type == DDJVU_DOCTYPE_OLD_INDEXED) {
        bridge_set_error(bridge, "Многофайловый DjVu не поддерживается: нужен один .djvu");
        goto fail;
    }

    unsigned int masks[3] = { 0x000000FFu, 0x0000FF00u, 0x00FF0000u };
    bridge->format = ddjvu_format_create(DDJVU_FORMAT_RGBMASK32, 3, masks);
    if (!bridge->format) {
        bridge_set_error(bridge, "Не удалось создать формат пикселей");
        goto fail;
    }
    ddjvu_format_set_row_order(bridge->format, 1);
    ddjvu_format_set_y_direction(bridge->format, 1);

    bridge_clear_error(bridge);
    return bridge;

fail:
    if (error && error_size > 0) {
        snprintf(error, error_size, "%s", bridge->error);
    }
    djvu_bridge_close(bridge);
    return NULL;
}

void djvu_bridge_close(DjVuBridge *bridge) {
    if (!bridge) {
        return;
    }
    if (bridge->format) {
        ddjvu_format_release(bridge->format);
        bridge->format = NULL;
    }
    if (bridge->document) {
        ddjvu_document_release(bridge->document);
        bridge->document = NULL;
    }
    if (bridge->context) {
        ddjvu_context_release(bridge->context);
        bridge->context = NULL;
    }
    free(bridge);
}

int32_t djvu_bridge_page_count(DjVuBridge *bridge) {
    if (!bridge || !bridge->document) {
        return 0;
    }
    return (int32_t)ddjvu_document_get_pagenum(bridge->document);
}

int djvu_bridge_page_size(DjVuBridge *bridge,
                          int32_t page,
                          int32_t *width,
                          int32_t *height,
                          int32_t *dpi) {
    if (!bridge || !bridge->document || !width || !height) {
        return 0;
    }

    bridge_clear_error(bridge);

    ddjvu_pageinfo_t info;
    memset(&info, 0, sizeof(info));

    ddjvu_status_t status;
    while ((status = ddjvu_document_get_pageinfo(bridge->document, page, &info)) < DDJVU_JOB_OK) {
        const ddjvu_message_t *message = ddjvu_message_wait(bridge->context);
        if (!message) {
            bridge_set_error(bridge, "Не удалось получить размер страницы");
            return 0;
        }
        bridge_capture_message(bridge, message);
        ddjvu_message_pop(bridge->context);
    }

    if (status != DDJVU_JOB_OK) {
        if (bridge->error[0] == '\0') {
            bridge_set_error(bridge, "Не удалось получить размер страницы");
        }
        return 0;
    }

    int32_t w = info.width;
    int32_t h = info.height;
    int rotation = info.rotation & 3;
    if (rotation == 1 || rotation == 3) {
        int32_t tmp = w;
        w = h;
        h = tmp;
    }

    if (w <= 0 || h <= 0) {
        bridge_set_error(bridge, "Страница DjVu пуста или повреждена");
        return 0;
    }

    *width = w;
    *height = h;
    if (dpi) {
        *dpi = info.dpi;
    }
    return 1;
}

/// Общий путь рендера: создаёт страницу, ждёт декодирования и копирует
/// запрошенный прямоугольник в RGBA-буфер.
static int bridge_render_rect(DjVuBridge *bridge,
                              int32_t page,
                              double scale,
                              int32_t crop_x,
                              int32_t crop_y,
                              int32_t crop_width,
                              int32_t crop_height,
                              uint8_t *buffer,
                              size_t buffer_size,
                              int32_t *out_width,
                              int32_t *out_height) {
    if (!bridge || !bridge->document || !bridge->format || !buffer) {
        return 0;
    }

    bridge_clear_error(bridge);

    if (!(scale > 0.0) || isinf(scale) || isnan(scale)) {
        bridge_set_error(bridge, "Некорректный масштаб рендера");
        return 0;
    }

    ddjvu_page_t *djvu_page = ddjvu_page_create_by_pageno(bridge->document, page);
    if (!djvu_page) {
        bridge_set_error(bridge, "Не удалось открыть страницу DjVu");
        return 0;
    }

    if (!bridge_wait_job(bridge, ddjvu_page_job(djvu_page))) {
        if (bridge->error[0] == '\0') {
            bridge_set_error(bridge, "Страница DjVu не декодировалась");
        }
        ddjvu_page_release(djvu_page);
        return 0;
    }

    int32_t source_width = (int32_t)ddjvu_page_get_width(djvu_page);
    int32_t source_height = (int32_t)ddjvu_page_get_height(djvu_page);
    if (source_width <= 0 || source_height <= 0) {
        bridge_set_error(bridge, "У страницы DjVu нулевой размер");
        ddjvu_page_release(djvu_page);
        return 0;
    }

    if (crop_width <= 0 || crop_height <= 0) {
        bridge_set_error(bridge, "Пустой прямоугольник рендера");
        ddjvu_page_release(djvu_page);
        return 0;
    }

    if (crop_x < 0) {
        crop_width += crop_x;
        crop_x = 0;
    }
    if (crop_y < 0) {
        crop_height += crop_y;
        crop_y = 0;
    }
    if (crop_x + crop_width > source_width) {
        crop_width = source_width - crop_x;
    }
    if (crop_y + crop_height > source_height) {
        crop_height = source_height - crop_y;
    }
    if (crop_width <= 0 || crop_height <= 0) {
        bridge_set_error(bridge, "Прямоугольник рендера вне страницы");
        ddjvu_page_release(djvu_page);
        return 0;
    }

    int32_t full_width = (int32_t)llround((double)source_width * scale);
    int32_t full_height = (int32_t)llround((double)source_height * scale);
    if (full_width <= 0 || full_height <= 0) {
        bridge_set_error(bridge, "Нулевой размер результата рендера");
        ddjvu_page_release(djvu_page);
        return 0;
    }

    int32_t render_x = (int32_t)llround((double)crop_x * scale);
    int32_t render_y = (int32_t)llround((double)crop_y * scale);
    int32_t render_width = (int32_t)llround((double)crop_width * scale);
    int32_t render_height = (int32_t)llround((double)crop_height * scale);

    if (render_x < 0) {
        render_width += render_x;
        render_x = 0;
    }
    if (render_y < 0) {
        render_height += render_y;
        render_y = 0;
    }
    if (render_x + render_width > full_width) {
        render_width = full_width - render_x;
    }
    if (render_y + render_height > full_height) {
        render_height = full_height - render_y;
    }
    if (render_width <= 0 || render_height <= 0) {
        bridge_set_error(bridge, "Нулевой размер фрагмента");
        ddjvu_page_release(djvu_page);
        return 0;
    }

    size_t required = (size_t)render_width * (size_t)render_height * 4u;
    if (buffer_size < required) {
        bridge_set_error(bridge, "Буфер меньше размера изображения");
        ddjvu_page_release(djvu_page);
        return 0;
    }

    ddjvu_rect_t page_rect;
    page_rect.x = 0;
    page_rect.y = 0;
    page_rect.w = (unsigned int)full_width;
    page_rect.h = (unsigned int)full_height;

    ddjvu_rect_t render_rect;
    render_rect.x = render_x;
    render_rect.y = render_y;
    render_rect.w = (unsigned int)render_width;
    render_rect.h = (unsigned int)render_height;

    int rendered = ddjvu_page_render(djvu_page,
                                     DDJVU_RENDER_COLOR,
                                     &page_rect,
                                     &render_rect,
                                     bridge->format,
                                     (unsigned long)render_width * 4u,
                                     (char *)buffer);
    ddjvu_page_release(djvu_page);

    if (!rendered) {
        bridge_set_error(bridge, "Не удалось отрисовать страницу DjVu");
        return 0;
    }

    if (out_width) {
        *out_width = render_width;
    }
    if (out_height) {
        *out_height = render_height;
    }
    return 1;
}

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
                            int32_t *out_height) {
    return bridge_render_rect(bridge,
                              page,
                              scale,
                              crop_x,
                              crop_y,
                              crop_width,
                              crop_height,
                              buffer,
                              buffer_size,
                              out_width,
                              out_height);
}

int djvu_bridge_render_rgba(DjVuBridge *bridge,
                            int32_t page,
                            int32_t width,
                            int32_t height,
                            uint8_t *buffer,
                            size_t buffer_size,
                            int32_t *out_width,
                            int32_t *out_height) {
    if (!bridge || !bridge->document) {
        return 0;
    }

    int32_t source_width = 0;
    int32_t source_height = 0;
    if (!djvu_bridge_page_size(bridge, page, &source_width, &source_height, NULL)) {
        return 0;
    }

    double scale = 1.0;
    if (width > 0 || height > 0) {
        double scale_x = width > 0 ? (double)width / (double)source_width : INFINITY;
        double scale_y = height > 0 ? (double)height / (double)source_height : INFINITY;
        scale = fmin(scale_x, scale_y);
    }
    if (!(scale > 0.0) || isinf(scale)) {
        scale = 1.0;
    }

    return bridge_render_rect(bridge,
                              page,
                              scale,
                              0,
                              0,
                              source_width,
                              source_height,
                              buffer,
                              buffer_size,
                              out_width,
                              out_height);
}

const char *djvu_bridge_error(DjVuBridge *bridge) {
    if (!bridge) {
        return "";
    }
    return bridge->error;
}
