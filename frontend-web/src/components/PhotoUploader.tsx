import { useState, useEffect, useRef, useCallback } from 'react';
import {
  Box,
  Typography,
  IconButton,
  CircularProgress,
  Dialog,
  DialogContent,
} from '@mui/material';
import {
  CloudUpload as CloudUploadIcon,
  Close as CloseIcon,
  Image as ImageIcon,
} from '@mui/icons-material';
import type { InspectionPhoto } from '@/types/inspection';
import { uploadPhoto, getAnswerPhotos, deletePhoto, fetchPhotoBlobUrl } from '@/api/media';

interface PhotoUploaderProps {
  /** ID ответа на пункт чек-листа. Пока ответ не сохранён — загрузка недоступна. */
  answerId?: string | null;
  /** Фото обязательно (например, ответ «Нет»). */
  required?: boolean;
  /** Только просмотр (инспекция завершена). */
  readOnly?: boolean;
  /** Колбэк изменения количества фото. */
  onPhotosChange?: (count: number) => void;
}

export default function PhotoUploader({
  answerId,
  required = false,
  readOnly = false,
  onPhotosChange,
}: PhotoUploaderProps) {
  const [photos, setPhotos] = useState<InspectionPhoto[]>([]);
  const [urls, setUrls] = useState<Record<string, string>>({});
  const [loading, setLoading] = useState(false);
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [preview, setPreview] = useState<string | null>(null);
  const inputRef = useRef<HTMLInputElement>(null);
  const urlsRef = useRef<Record<string, string>>({});

  const revokeAll = useCallback(() => {
    Object.values(urlsRef.current).forEach((u) => URL.revokeObjectURL(u));
    urlsRef.current = {};
  }, []);

  const loadPhotos = useCallback(async () => {
    if (!answerId) {
      setPhotos([]);
      setUrls({});
      onPhotosChange?.(0);
      return;
    }
    setLoading(true);
    setError(null);
    try {
      const list = await getAnswerPhotos(answerId);
      const newUrls: Record<string, string> = {};
      for (const p of list) {
        try {
          newUrls[p.id] = await fetchPhotoBlobUrl(p.id);
        } catch {
          // Файл недоступен — покажем заглушку
        }
      }
      revokeAll();
      urlsRef.current = newUrls;
      setUrls(newUrls);
      setPhotos(list);
      onPhotosChange?.(list.length);
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Ошибка загрузки фото');
    } finally {
      setLoading(false);
    }
  }, [answerId, onPhotosChange, revokeAll]);

  useEffect(() => {
    loadPhotos();
    return () => {
      revokeAll();
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [answerId]);

  const handleSelectFile = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    e.target.value = '';
    if (!file || !answerId) return;
    if (!file.type.startsWith('image/')) {
      setError('Допускаются только изображения');
      return;
    }
    setUploading(true);
    setError(null);
    try {
      await uploadPhoto(answerId, file);
      await loadPhotos();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Ошибка загрузки фото');
    } finally {
      setUploading(false);
    }
  };

  const handleDelete = async (photoId: string) => {
    if (!window.confirm('Удалить фото?')) return;
    setError(null);
    try {
      await deletePhoto(photoId);
      await loadPhotos();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Ошибка удаления фото');
    }
  };

  if (!answerId) {
    return (
      <Box sx={{ mt: 1, mb: 1 }}>
        <Typography variant="caption" color="text.secondary">
          {readOnly ? 'Нет фото' : 'Сохраните ответ, чтобы прикрепить фото'}
        </Typography>
      </Box>
    );
  }

  const showRequiredError = required && !readOnly && photos.length === 0;

  return (
    <Box sx={{ mt: 1, mb: 1 }}>
      <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
        <IconButton
          size="small"
          color="primary"
          disabled={readOnly || uploading}
          onClick={() => inputRef.current?.click()}
          title="Прикрепить фото"
        >
          <CloudUploadIcon />
        </IconButton>
        <Typography
          variant="caption"
          color={showRequiredError ? 'error.main' : 'text.secondary'}
        >
          {uploading
            ? 'Загрузка…'
            : required
              ? photos.length === 0
                ? 'Фото обязательно'
                : `Фото: ${photos.length}`
              : photos.length > 0
                ? `Фото: ${photos.length}`
                : 'Прикрепить фото'}
        </Typography>
        {loading && <CircularProgress size={14} />}
        <input
          ref={inputRef}
          type="file"
          accept="image/*"
          capture="environment"
          hidden
          onChange={handleSelectFile}
        />
      </Box>

      {error && (
        <Typography variant="caption" color="error.main" sx={{ display: 'block' }}>
          {error}
        </Typography>
      )}
      {showRequiredError && (
        <Typography variant="caption" color="error.main" sx={{ display: 'block' }}>
          Необходимо прикрепить фото
        </Typography>
      )}

      {photos.length > 0 && (
        <Box sx={{ display: 'flex', gap: 1, flexWrap: 'wrap', mt: 1 }}>
          {photos.map((p) => (
            <Box
              key={p.id}
              sx={{
                position: 'relative',
                width: 72,
                height: 72,
                borderRadius: 1,
                overflow: 'hidden',
                border: '1px solid',
                borderColor: 'divider',
                bgcolor: 'background.paper',
              }}
            >
              {urls[p.id] ? (
                <img
                  src={urls[p.id]}
                  alt="Фото"
                  style={{
                    width: '100%',
                    height: '100%',
                    objectFit: 'cover',
                    cursor: 'zoom-in',
                  }}
                  onClick={() => setPreview(urls[p.id])}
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
                  <ImageIcon fontSize="small" color="disabled" />
                </Box>
              )}
              {!readOnly && (
                <IconButton
                  size="small"
                  onClick={() => handleDelete(p.id)}
                  sx={{
                    position: 'absolute',
                    top: 0,
                    right: 0,
                    bgcolor: 'rgba(0,0,0,0.5)',
                    color: '#fff',
                    p: 0.25,
                    '&:hover': { bgcolor: 'rgba(0,0,0,0.7)' },
                  }}
                >
                  <CloseIcon sx={{ fontSize: 14 }} />
                </IconButton>
              )}
            </Box>
          ))}
        </Box>
      )}

      <Dialog open={!!preview} onClose={() => setPreview(null)} maxWidth="md">
        <DialogContent sx={{ p: 1 }}>
          {preview && (
            <img
              src={preview}
              alt="Просмотр"
              style={{ maxWidth: '80vw', maxHeight: '80vh', display: 'block' }}
            />
          )}
        </DialogContent>
      </Dialog>
    </Box>
  );
}
