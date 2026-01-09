# Скрипт для склейки видео с внешними аудио файлами.
Часто так бывает, что при скачивании аниме озвучка не находится внутри видео контейнера, а вынесена в отдельную папку. Используйте этот скрипт, чтобы эффективно склеивать озвучки с видео в Linux.

## Для работы скрипта необходимы утилиты ffmpeg и parallel
```
# Arch Linux
sudo pacman -S ffmpeg parallel

# Debian/Ubuntu
sudo apt update && sudo apt install ffmpeg parallel -y

# Fedora
sudo dnf install ffmpeg parallel -y
```
## Пример использования 
```
./glue_videos_with_audos.sh [путь_к_папке_с_видео] [путь_к_папке_с_аудио] [путь_к_папке_с_выходными_файлами]
```

# ENGLISH:
# Video and Audio Merger Script
It often happens that when downloading anime, the audio track is not embedded in the video container but is placed in a separate folder. Use this script to efficiently merge audio tracks with video files in Linux.


## Required Utilities: ffmpeg and parallel
```
# Arch Linux
sudo pacman -S ffmpeg parallel

# Debian/Ubuntu
sudo apt update && sudo apt install ffmpeg parallel -y

# Fedora
sudo dnf install ffmpeg parallel -y
```
# Usage Example
```
./glue_videos_with_audos.sh [путь_к_папке_с_видео] [путь_к_папке_с_аудио] [путь_к_папке_с_выходными_файлами]
```
