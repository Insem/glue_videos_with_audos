#!/bin/bash

# Скрипт для добавления аудиофайлов к видеофайлам с одинаковыми именами
# Использует MPEG аудиокодек и многопоточность

# Показ справки
show_help() {
  cat <<EOF
Использование: $0 [ОПЦИИ] <папка_с_видео> <папка_с_аудио> <выходная_папка>

Обязательные аргументы:
  <папка_с_видео>     Путь к папке с видеофайлами
  <папка_с_аудио>     Путь к папке с аудиофайлами
  <выходная_папка>    Путь для сохранения обработанных файлов

Опции:
  -h, --help          Показать эту справку и выйти
  -t, --threads N     Количество потоков для параллельной обработки (по умолчанию: 4)

Примеры:
  $0 ./videos ./audio ./output                    # Использует 4 потока (по умолчанию)
  $0 -t 8 ./videos ./audio ./output              # Использует 8 потоков
  $0 --threads 2 /path/to/videos /path/to/audio /path/to/output

Требования:
  1. Имена видео и аудио файлов должны совпадать (без расширения)
  2. Форматы: видео - mp4, mkv, avi, mov; аудио - mp3, wav, aac, m4a
  3. FFmpeg должен быть установлен в системе

Установка FFmpeg:
  Для Arch: sudo pacman -S ffmpeg
  Для Ubuntu/Debian: sudo apt install ffmpeg
  Для CentOS/RHEL: sudo yum install ffmpeg
  Для macOS: brew install ffmpeg
EOF
}

# Парсинг аргументов
parse_args() {
  # Значения по умолчанию
  THREADS=4
  POSITIONAL_ARGS=()

  while [[ $# -gt 0 ]]; do
    case $1 in
    -h | --help)
      show_help
      exit 0
      ;;
    -t | --threads)
      if [[ -n "$2" && "$2" =~ ^[1-9][0-9]*$ ]]; then
        THREADS="$2"
        shift 2
      else
        echo "Ошибка: Для опции -t/--threads требуется целое число больше 0"
        exit 1
      fi
      ;;
    --threads=*)
      threads_value="${1#*=}"
      if [[ "$threads_value" =~ ^[1-9][0-9]*$ ]]; then
        THREADS="$threads_value"
        shift
      else
        echo "Ошибка: Для опции --threads требуется целое число больше 0"
        exit 1
      fi
      ;;
    -* | --*)
      echo "Ошибка: Неизвестная опция $1"
      show_help
      exit 1
      ;;
    *)
      POSITIONAL_ARGS+=("$1")
      shift
      ;;
    esac
  done

  # Устанавливаем позиционные аргументы
  set -- "${POSITIONAL_ARGS[@]}"

  # Проверяем количество аргументов
  if [ $# -ne 3 ]; then
    echo "Ошибка: Неверное количество аргументов"
    echo ""
    show_help
    exit 1
  fi

  VIDEO_DIR="$1"
  AUDIO_DIR="$2"
  OUTPUT_DIR="$3"
}

# Проверяем наличие ffmpeg
check_ffmpeg() {
  if ! command -v ffmpeg &>/dev/null; then
    echo "Ошибка: ffmpeg не установлен. Установите его сначала."
    echo ""
    echo "Для Arch: sudo pacman -S ffmpeg"
    echo "Для Ubuntu/Debian: sudo apt install ffmpeg"
    echo "Для CentOS/RHEL: sudo yum install ffmpeg"
    echo "Для macOS: brew install ffmpeg"
    exit 1
  fi
}

# Проверяем аргументы
check_arguments() {
  if [ ! -d "$VIDEO_DIR" ]; then
    echo "Ошибка: Папка с видео '$VIDEO_DIR' не найдена"
    exit 1
  fi

  if [ ! -d "$AUDIO_DIR" ]; then
    echo "Ошибка: Папка с аудио '$AUDIO_DIR' не найдена"
    exit 1
  fi

  if ! [[ "$THREADS" =~ ^[1-9][0-9]*$ ]]; then
    echo "Ошибка: Количество потоков должно быть целым числом больше 0"
    exit 1
  fi
}

# Функция для обработки одного файла
process_file() {
  local video_file="$1"
  local audio_file="$2"
  local output_dir="$3"

  # Получаем имя файла без расширения
  local video_basename=$(basename "$video_file")
  local video_name="${video_basename%.*}"
  local video_ext="${video_basename##*.}"

  # Формируем путь к выходному файлу
  local output_file="${output_dir}/${video_name}_with_audio.${video_ext}"

  echo "Обработка: $video_basename + $(basename "$audio_file")"

  # Выполняем команду ffmpeg с mpeg аудиокодеком
  ffmpeg -i "$video_file" -i "$audio_file" \
    -c:v copy \
    -map 0:v:0 \
    -map 1:a:0 \
    -shortest \
    -y \
    "$output_file" 2>/dev/null

  local result=$?

  if [ $result -eq 0 ]; then
    echo "✓ Успешно: $video_basename -> $(basename "$output_file")"
    return 0
  else
    echo "✗ Ошибка: $video_basename"
    return 1
  fi
}

# Основная функция
main() {
  # Парсим аргументы
  parse_args "$@"

  # Проверяем ffmpeg
  check_ffmpeg

  # Проверяем остальные аргументы
  check_arguments

  # Создаем папку для результатов
  mkdir -p "$OUTPUT_DIR"

  # Экспортируем функцию для использования в параллельных процессах
  export -f process_file

  # Счетчики для статистики
  success_count=0
  total_count=0

  echo "========================================"
  echo "Начинаю обработку файлов"
  echo "Видео из: $VIDEO_DIR"
  echo "Аудио из: $AUDIO_DIR"
  echo "Результаты в: $OUTPUT_DIR"
  echo "Потоков: $THREADS"
  echo "========================================"
  echo ""

  # Создаем массив для хранения команд
  declare -a commands
  declare -a processed_files

  # Ищем пары видео-аудио файлов
  for video_file in "$VIDEO_DIR"/*; do
    # Проверяем, что это файл (не директория)
    if [ ! -f "$video_file" ]; then
      continue
    fi

    # Получаем имя файла без расширения
    video_basename=$(basename "$video_file")
    video_name="${video_basename%.*}"

    # Ищем соответствующий аудиофайл
    audio_file=$(find "${AUDIO_DIR}/${video_name}".* 2>/dev/null | head -n 1)

    if [ ! -f "$audio_file" ]; then
      echo "⚠  Не найден аудиофайл для: $video_basename"
      continue
    fi

    # Добавляем команду в массив
    commands+=("process_file \"$video_file\" \"$audio_file\" \"$OUTPUT_DIR\"")
    processed_files+=("$video_basename")
    ((total_count++))
  done

  echo ""
  echo "Найдено пар для обработки: $total_count"
  echo ""

  if [ $total_count -eq 0 ]; then
    echo "Нет файлов для обработки. Проверьте:"
    echo "1. Файлы в папках $VIDEO_DIR и $AUDIO_DIR"
    echo "2. Совпадение имен файлов (без расширения)"
    exit 0
  fi

  echo "Начинаю обработку с использованием $THREADS потоков..."
  echo ""

  # Используем GNU Parallel если установлен, иначе используем xargs
  if command -v parallel &>/dev/null; then
    printf "%s\n" "${commands[@]}" | parallel -j "$THREADS" {}
  else
    # Используем xargs как альтернативу
    printf "%s\n" "${commands[@]}" | xargs -I {} -P "$THREADS" bash -c "{}"
  fi

  echo ""
  echo "========================================"
  echo "ОБРАБОТКА ЗАВЕРШЕНА"
  echo "========================================"
  echo "Всего файлов: $total_count"
  echo ""
  echo "Обработанные файлы сохранены в: $OUTPUT_DIR"
  echo ""

  # Показываем список созданных файлов
  if [ -d "$OUTPUT_DIR" ] && [ "$(ls -A "$OUTPUT_DIR" 2>/dev/null)" ]; then
    echo "Список созданных файлов:"
    ls -lh "$OUTPUT_DIR/"
  else
    echo "Выходная папка пуста или не существует"
  fi
}

# Запуск основной функции
main "$@"
