import { Box, Typography, Button, useTheme } from '@mui/material';
import { ArrowBack as ArrowBackIcon } from '@mui/icons-material';
import type { ReactNode } from 'react';

export interface PageHeaderProps {
  icon: ReactNode;
  title: string;
  subtitle?: string;
  /** Дополнительные строки подзаголовка (каждая — с новой строки). */
  subtitleLines?: string[];
  /** Текст кнопки «Назад». Если не задан — кнопка не показывается. */
  backText?: string;
  onBack?: () => void;
  /** Дополнительные действия справа от заголовка (например, кнопка «Новая инспекция»). */
  action?: ReactNode;
}

/**
 * Единая «шапка» страницы в стиле страницы создания инспекции:
 * градиентный баннер с плашкой-иконкой, заголовком, подзаголовком и кнопкой «Назад».
 */
export default function PageHeader({
  icon,
  title,
  subtitle,
  subtitleLines,
  backText,
  onBack,
  action,
}: PageHeaderProps) {
  const theme = useTheme();
  return (
    <Box
      sx={{
        display: 'flex',
        alignItems: 'center',
        gap: 2,
        mb: 3,
        p: { xs: 2, md: 3 },
        borderRadius: 3,
        background: `linear-gradient(135deg, ${theme.palette.primary.dark} 0%, ${theme.palette.primary.main} 50%, ${theme.palette.primary.light} 100%)`,
        color: '#fff',
        boxShadow: '0 8px 24px rgba(21, 101, 192, 0.30)',
        flexWrap: 'wrap',
      }}
    >
      <Box
        sx={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          width: 52,
          height: 52,
          borderRadius: 2,
          bgcolor: 'rgba(255,255,255,0.18)',
          flexShrink: 0,
        }}
      >
        {icon}
      </Box>
      <Box sx={{ flex: 1, minWidth: 180 }}>
        <Typography variant="h5" sx={{ fontWeight: 700, color: '#fff' }}>
          {title}
        </Typography>
        {subtitle && (
          <Typography variant="body2" sx={{ color: 'rgba(255,255,255,0.85)' }}>
            {subtitle}
          </Typography>
        )}
        {subtitleLines && subtitleLines.length > 0 && (
          <Box sx={{ mt: subtitle ? 0.75 : 0.5, display: 'flex', flexDirection: 'column', gap: 0.25 }}>
            {subtitleLines.map((line, idx) => (
              <Typography
                key={idx}
                variant="body2"
                sx={{ color: 'rgba(255,255,255,0.9)', display: 'block', lineHeight: 1.35 }}
              >
                {line}
              </Typography>
            ))}
          </Box>
        )}
      </Box>
      {action}
      {backText && (
        <Button
          startIcon={<ArrowBackIcon />}
          onClick={onBack}
          size="small"
          sx={{
            color: '#fff',
            borderColor: 'rgba(255,255,255,0.5)',
            '&:hover': { borderColor: '#fff', bgcolor: 'rgba(255,255,255,0.12)' },
          }}
          variant="outlined"
        >
          {backText}
        </Button>
      )}
    </Box>
  );
}