import { useEffect, useRef, useState } from 'react';
import { Box, Dialog, IconButton, Typography, CircularProgress } from '@mui/material';
import {
  Close as CloseIcon,
  ChevronLeft as ChevronLeftIcon,
  ChevronRight as ChevronRightIcon,
  Image as ImageIcon,
} from '@mui/icons-material';
import type { InspectionPhoto } from '@/types/inspection';
import { fetchPhotoBlobUrl } from '@/api/media';

interface PhotoThumbnailsProps {
  photos: InspectionPhoto[];
  /** Размер миниатюры в px. */
  size?: number;
  /** Сколько миниатюр показать до кнопки «+N». */
  maxVisible?: number;
  /** Остановить всплытие клика (например, если карточка кликабельна целиком). */
  stopPropagation?: boolean;
}

export default function PhotoThumbnails({
  photos,
  size = 56,
  maxVisible,
  stopPropagation = false,
}: PhotoThumbnailsProps) {
  const [urls, setUrls] = useState<Record<string, string>>({});
  const [loading, setLoading] = useState(false);
  const [previewIndex, setPreviewIndex] = useState<number | null>(null);
  const urlsRef = useRef<Record<string, string>>({});

  const photoIdsKey = photos.map((p) => p.id).join(',');

  useEffect(() => {
    let cancelled = false;
    const load = async () => {
      if (photos.length === 0) {
        Object.values(urlsRef.current).forEach((u) => URL.revokeObjectURL(u));
        urlsRef.current = {};
        setUrls({});
        setLoading(false);
        return;
      }
      setLoading(true);
      const next: Record<string, string> = {};
      for (const p of photos) {
        try {
          next[p.id] = await fetchPhotoBlobUrl(p.id);
        } catch {
          // Файл недоступен — покажем заглушку
        }
      }
      if (cancelled) {
        Object.values(next).forEach((u) => URL.revokeObjectURL(u));
        return;
      }
      Object.values(urlsRef.current).forEach((u) => URL.revokeObjectURL(u));
      urlsRef.current = next;
      setUrls(next);
      setLoading(false);
    };
    load();
    return () => {
      cancelled = true;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [photoIdsKey]);

  useEffect(
    () => () => {
      Object.values(urlsRef.current).forEach((u) => URL.revokeObjectURL(u));
      urlsRef.current = {};
    },
    []
  );

  if (photos.length === 0) return null;

  const visible =
    typeof maxVisible === 'number' && maxVisible > 0
      ? photos.slice(0, maxVisible)
      : photos;
  const hiddenCount = photos.length - visible.length;

  const openPreview = (e: React.MouseEvent, index: number) => {
    if (stopPropagation) e.stopPropagation();
    setPreviewIndex(index);
  };

  const closePreview = () => {
    setPreviewIndex(null);
  };

  const showPrev = (e: React.MouseEvent) => {
    if (stopPropagation) e.stopPropagation();
    setPreviewIndex((idx) =>
      idx == null ? idx : (idx - 1 + photos.length) % photos.length
    );
  };

  const showNext = (e: React.MouseEvent) => {
    if (stopPropagation) e.stopPropagation();
    setPreviewIndex((idx) => (idx == null ? idx : (idx + 1) % photos.length));
  };

  const previewPhoto = previewIndex != null ? photos[previewIndex] : null;
  const previewUrl = previewPhoto ? urls[previewPhoto.id] : undefined;

  return (
    <Box
      sx={{ display: 'flex', gap: 1, flexWrap: 'wrap', alignItems: 'center' }}
      onClick={(e) => {
        if (stopPropagation) e.stopPropagation();
      }}
    >
      {visible.map((p, idx) => (
        <Box
          key={p.id}
          sx={{
            position: 'relative',
            width: size,
            height: size,
            borderRadius: 1,
            overflow: 'hidden',
            border: '1px solid',
            borderColor: 'divider',
            bgcolor: 'background.paper',
            flexShrink: 0,
          }}
        >
          {urls[p.id] ? (
            <img
              src={urls[p.id]}
              alt={`Фото ${idx + 1}`}
              style={{
                width: '100%',
                height: '100%',
                objectFit: 'cover',
                cursor: 'zoom-in',
                display: 'block',
              }}
              onClick={(e) => openPreview(e, idx)}
            />
          ) : (
            <Box
              sx={{
                width: '100%',
                height: '100%',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
              }}
            >
              {loading ? (
                <CircularProgress size={16} />
              ) : (
                <ImageIcon fontSize="small" color="disabled" />
              )}
            </Box>
          )}
        </Box>
      ))}

      {hiddenCount > 0 && (
        <Box
          onClick={(e) => openPreview(e, visible.length)}
          sx={{
            width: size,
            height: size,
            borderRadius: 1,
            border: '1px dashed',
            borderColor: 'divider',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            cursor: 'pointer',
            color: 'text.secondary',
            fontWeight: 600,
            fontSize: 13,
            flexShrink: 0,
            bgcolor: 'action.hover',
          }}
        >
          +{hiddenCount}
        </Box>
      )}

      <Dialog open={previewIndex !== null} onClose={closePreview} maxWidth="md">
        <Box
          sx={{
            position: 'relative',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            bgcolor: '#000',
          }}
        >
          <IconButton
            size="small"
            onClick={closePreview}
            sx={{
              position: 'absolute',
              top: 8,
              right: 8,
              bgcolor: 'rgba(0,0,0,0.55)',
              color: '#fff',
              zIndex: 2,
              '&:hover': { bgcolor: 'rgba(0,0,0,0.8)' },
            }}
          >
            <CloseIcon fontSize="small" />
          </IconButton>

          {photos.length > 1 && (
            <IconButton
              size="small"
              onClick={showPrev}
              sx={{
                position: 'absolute',
                left: 8,
                bgcolor: 'rgba(0,0,0,0.55)',
                color: '#fff',
                zIndex: 2,
                '&:hover': { bgcolor: 'rgba(0,0,0,0.8)' },
              }}
            >
              <ChevronLeftIcon />
            </IconButton>
          )}

          {previewUrl ? (
            <img
              src={previewUrl}
              alt="Просмотр фото"
              style={{
                maxWidth: '80vw',
                maxHeight: '80vh',
                display: 'block',
                objectFit: 'contain',
              }}
            />
          ) : (
            <Box
              sx={{
                width: 320,
                height: 240,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                color: '#fff',
              }}
            >
              <CircularProgress color="inherit" size={28} />
            </Box>
          )}

          {photos.length > 1 && (
            <IconButton
              size="small"
              onClick={showNext}
              sx={{
                position: 'absolute',
                right: 8,
                bgcolor: 'rgba(0,0,0,0.55)',
                color: '#fff',
                zIndex: 2,
                '&:hover': { bgcolor: 'rgba(0,0,0,0.8)' },
              }}
            >
              <ChevronRightIcon />
            </IconButton>
          )}

          {photos.length > 1 && previewIndex != null && (
            <Typography
              variant="caption"
              sx={{
                position: 'absolute',
                bottom: 8,
                px: 1,
                py: 0.25,
                borderRadius: 1,
                bgcolor: 'rgba(0,0,0,0.55)',
                color: '#fff',
              }}
            >
              {previewIndex + 1} / {photos.length}
            </Typography>
          )}
        </Box>
      </Dialog>
    </Box>
  );
}
