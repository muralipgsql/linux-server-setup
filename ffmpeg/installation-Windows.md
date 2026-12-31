# FFmpeg and yt-dlp on Windows

A short guide to installing **FFmpeg** and **yt-dlp** on Windows, then
downloading individual YouTube videos or complete playlists.

> **Note:** Download only videos you own or have permission to save, and
> follow YouTube's Terms of Service and applicable copyright laws.

## 1. Install FFmpeg

Open **Command Prompt**. Administrator privileges may be required for
package installation.

``` cmd
winget install Gyan.FFmpeg
```

Verify the installation:

``` cmd
ffmpeg -version
ffprobe -version
```

-   **FFmpeg** processes and converts video and audio.
-   **FFprobe** displays media information. It is included with FFmpeg.

If Windows cannot find `ffmpeg`, close and reopen Command Prompt so the
updated PATH can be loaded.

## 2. Install yt-dlp

Install yt-dlp using WinGet:

``` cmd
winget install yt-dlp.yt-dlp
```

Verify:

``` cmd
yt-dlp --version
```

## 3. Create a download folder

For example, create and open `D:\YouTube`:

``` cmd
mkdir D:\YouTube
cd /d D:\YouTube
```

## 4. Download one YouTube video

Replace `YOUTUBE_URL` with the video URL:

``` cmd
yt-dlp -f "bv*+ba/b" --merge-output-format mp4 "YOUTUBE_URL"
```

This asks yt-dlp for the best available video and audio streams and
merges them into an MP4 when possible. FFmpeg is used for merging.

## 5. Download a complete playlist

Replace `PLAYLIST_URL` with the playlist URL:

``` cmd
yt-dlp -f "bv*+ba/b" --merge-output-format mp4 -o "%(playlist_index)03d - %(title)s.%(ext)s" "PLAYLIST_URL"
```

The output template prefixes each file with its playlist position,
helping keep the videos in order. Only videos accessible to your account
and yt-dlp can be downloaded.

## 6. Download audio as MP3

Replace `YOUTUBE_URL` with the video URL:

``` cmd
yt-dlp -x --audio-format mp3 "YOUTUBE_URL"
```

This extracts the audio and converts it to MP3 using FFmpeg.

## 7. Update yt-dlp

If you installed yt-dlp using WinGet, update it with:

``` cmd
winget upgrade yt-dlp.yt-dlp
```

For a standalone yt-dlp executable installation, use:

``` cmd
yt-dlp -U
```

Use the update method that matches how you installed yt-dlp.

## 8. Useful checks

Check installed versions:

``` cmd
ffmpeg -version
ffprobe -version
yt-dlp --version
```

View available formats for a video:

``` cmd
yt-dlp -F "YOUTUBE_URL"
```

## Quick reference

  Tool / format   Purpose
  --------------- --------------------------------------------
  FFmpeg          Process and convert video/audio
  FFprobe         Inspect media files
  yt-dlp          Download supported video and audio streams
  MP4             Common video container
  MP3             Common audio format

## Recommended setup

Use **FFmpeg + yt-dlp** together. Keep both tools updated and download
only content you are authorized to save.
