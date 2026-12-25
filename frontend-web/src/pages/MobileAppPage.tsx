import { useState, useCallback, useEffect } from 'react';
import {
  Box,
  Card,
  CardContent,
  Typography,
  Button,
  Grid,
  Chip,
  Alert,
  Divider,
  Stack,
  alpha,
} from '@mui/material';
import DownloadIcon from '@mui/icons-material/Download';
import AndroidIcon from '@mui/icons-material/Android';
import QrCode2Icon from '@mui/icons-material/QrCode2';
import PhoneAndroidIcon from '@mui/icons-material/PhoneAndroid';
import SecurityIcon from '@mui/icons-material/Security';
import CloudSyncIcon from '@mui/icons-material/CloudSync';
import InfoIcon from '@mui/icons-material/Info';
import QRCode from 'qrcode';

const APP_VERSION = '3.2.0';
const APK_DOWNLOAD_URL = `https://github.com/ayarcev76/inspectra/releases/download/v${APP_VERSION}/inspectra-mobile.apk`;

// Feature row component
function FeatureRow({ icon, title, desc }: { icon: React.ReactNode; title: string; desc: string }) {
  return (
    <Box sx={{ display: 'flex', gap: 2, alignItems: 'flex-start' }}>
      <Box sx={{ mt: 0.25 }}>{icon}</Box>
      <Box>
        <Typography variant="body2" sx={{ fontWeight: 600, color: '#0f172a' }}>
          {title}
        </Typography>
        <Typography variant="caption" sx={{ color: '#64748b' }}>
          {desc}
        </Typography>
      </Box>
    </Box>
  );
}

export default function MobileAppPage() {
  const [qrCodeUrl, setQrCodeUrl] = useState<string>('');
  const [isApkAvailable, setIsApkAvailable] = useState<boolean>(false);

  const generateQRCode = useCallback(async () => {
    try {
      const url = await QRCode.toDataURL(APK_DOWNLOAD_URL, {
        width: 256,
        margin: 2,
        color: {
          dark: '#0f172a',
          light: '#f8fafc',
        },
      });
      setQrCodeUrl(url);
      setIsApkAvailable(true);
    } catch (err) {
      console.error('QR code generation failed:', err);
      setIsApkAvailable(false);
    }
  }, []);

  useEffect(() => {
    generateQRCode();
  }, [generateQRCode]);

  return (
    <Box>
      {/* Header */}
      <Box
        sx={{
          mb: 4,
          p: { xs: 2, md: 3 },
          borderRadius: 3,
          background: 'linear-gradient(135deg, #1565c0 0%, #1e88e5 50%, #42a5f5 100%)',
          color: '#fff',
          boxShadow: '0 8px 24px rgba(21, 101, 192, 0.30)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 2,
          flexWrap: 'wrap',
        }}
      >
        <Stack direction="row" alignItems="center" gap={2}>
          <Box
            sx={{
              width: 56,
              height: 56,
              borderRadius: 2,
              background: 'rgba(255,255,255,0.18)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <PhoneAndroidIcon sx={{ fontSize: 32, color: 'white' }} />
          </Box>
          <Box>
            <Typography variant="h4" sx={{ fontWeight: 800, color: '#fff', fontFamily: "'Manrope', sans-serif" }}>
              Мобильное приложение
            </Typography>
            <Typography variant="body2" sx={{ color: 'rgba(255,255,255,0.85)', mt: 0.25 }}>
              Инспектируйте прямо на месте — чек-листы, фото, offline-режим
            </Typography>
          </Box>
        </Stack>
        <Chip
          label={isApkAvailable ? "Android" : "Скоро будет доступно"}
          size="small"
          sx={{
            backgroundColor: isApkAvailable ? 'rgba(255,255,255,0.2)' : alpha('#f59e0b', 0.2),
            color: isApkAvailable ? '#fff' : '#d97706',
            fontWeight: 600,
            fontSize: '0.75rem',
            border: isApkAvailable ? '1px solid rgba(255,255,255,0.5)' : undefined,
          }}
        />
      </Box>

      <Grid container spacing={3}>
        {/* Download Card */}
        <Grid item xs={12} md={7}>
          <Card sx={{ height: '100%', borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <CardContent sx={{ p: 4 }}>
              <Typography variant="h6" sx={{ fontWeight: 700, mb: 2, fontFamily: "'Manrope', sans-serif" }}>
                Скачать для Android
              </Typography>

              {isApkAvailable ? (
                <>
                  <Typography variant="body2" sx={{ color: '#64748b', mb: 3 }}>
                    Совместимо с Android 8.0+. Установите APK-файл на устройство.
                    При первом запуске разрешите установку из неизвестных источников.
                  </Typography>

                  <Button
                    variant="contained"
                    size="large"
                    startIcon={<DownloadIcon />}
                    href={APK_DOWNLOAD_URL}
                    download="inspectra-mobile.apk"
                    sx={{
                      backgroundColor: '#10b981',
                      '&:hover': { backgroundColor: '#059669' },
                      px: 4,
                      py: 1.25,
                      fontWeight: 700,
                      borderRadius: 2,
                      boxShadow: '0 4px 12px rgba(16,185,129,0.3)',
                    }}
                  >
                    Загрузить APK (v{APP_VERSION})
                  </Button>
                </>
              ) : (
                <Alert
                  severity="info"
                  icon={<InfoIcon />}
                  sx={{
                    mb: 3,
                    backgroundColor: alpha('#3b82f6', 0.05),
                    borderColor: alpha('#3b82f6', 0.2),
                    '& .MuiAlert-icon': { color: '#3b82f6' },
                  }}
                >
                  <Typography variant="body2">
                    <strong>Приложение скоро будет доступно.</strong> APK-файл загружается на GitHub Releases.
                    Следите за обновлениями или подключитесь к бета-тестированию.
                  </Typography>
                </Alert>
              )}

              <Divider sx={{ my: 3 }} />

              {/* Features */}
              <Typography variant="subtitle2" sx={{ fontWeight: 600, mb: 2, color: '#0f172a' }}>
                Возможности
              </Typography>
              <Stack spacing={2}>
                <FeatureRow
                  icon={<CloudSyncIcon sx={{ color: '#10b981' }} />}
                  title="Синхронизация с сервером"
                  desc="Автоматическая синхронизация данных при подключении"
                />
                <FeatureRow
                  icon={<SecurityIcon sx={{ color: '#10b981' }} />}
                  title="Безопасный доступ"
                  desc="JWT-токены, refresh token, ротация сессий"
                />
                <FeatureRow
                  icon={<AndroidIcon sx={{ color: '#10b981' }} />}
                  title="Offline-режим"
                  desc="Заполняйте чек-листы без интернета, данные сохранятся"
                />
              </Stack>
            </CardContent>
          </Card>
        </Grid>

        {/* QR Code Card */}
        <Grid item xs={12} md={5}>
          <Card sx={{ height: '100%', borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <CardContent sx={{ p: 4, textAlign: 'center' }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 2, justifyContent: 'center' }}>
                <QrCode2Icon sx={{ color: '#10b981' }} />
                <Typography variant="h6" sx={{ fontWeight: 700, fontFamily: "'Manrope', sans-serif" }}>
                  Быстрое скачивание
                </Typography>
              </Box>
              <Typography variant="body2" sx={{ color: '#64748b', mb: 3 }}>
                Наведите камеру телефона на QR-код для перехода к загрузке
              </Typography>

              <Box
                sx={{
                  mx: 'auto',
                  p: 2,
                  backgroundColor: 'white',
                  borderRadius: 3,
                  boxShadow: '0 4px 16px rgba(0,0,0,0.06)',
                  border: '1px solid #e2e8f0',
                }}
              >
                {qrCodeUrl ? (
                  <img
                    src={qrCodeUrl}
                    alt="QR Code для скачивания APK"
                    style={{ width: 256, height: 256, display: 'block' }}
                  />
                ) : (
                  <Box
                    sx={{
                      width: 256,
                      height: 256,
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      backgroundColor: '#f8fafc',
                      borderRadius: 2,
                    }}
                  >
                    <Box sx={{ textAlign: 'center' }}>
                      <Box
                        sx={{
                          mx: 'auto',
                          width: 40,
                          height: 40,
                          borderRadius: '50%',
                          border: '3px solid #e2e8f0',
                          borderTopColor: '#10b981',
                          animation: 'spin 1s linear infinite',
                          mb: 1.5,
                        }}
                      />
                      <Typography variant="caption" sx={{ color: '#94a3b8' }}>
                        Генерация QR-кода...
                      </Typography>
                      <style>{`@keyframes spin { to { transform: rotate(360deg); } }`}</style>
                    </Box>
                  </Box>
                )}
              </Box>

              <Typography variant="caption" sx={{ color: '#94a3b8', mt: 2, display: 'block' }}>
                {APK_DOWNLOAD_URL}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      {/* Installation Instructions */}
      <Card sx={{ mt: 3, borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
        <CardContent sx={{ p: 4 }}>
          <Typography variant="h6" sx={{ fontWeight: 700, mb: 3, fontFamily: "'Manrope', sans-serif" }}>
            Инструкция по установке
          </Typography>
          <Grid container spacing={3}>
            {[
              { step: '1', title: 'Скачайте APK', desc: 'Нажмите кнопку «Загрузить APK» выше' },
              { step: '2', title: 'Передайте на устройство', desc: 'Отправьте файл на телефон (USB, мессенджер, облако)' },
              { step: '3', title: 'Установите', desc: 'Откройте APK и разрешите установку из неизвестных источников' },
              { step: '4', title: 'Войдите', desc: 'Введите email и пароль от учётной записи' },
            ].map((item) => (
              <Grid item xs={6} md={3} key={item.step}>
                <Box sx={{ textAlign: 'center', px: 1 }}>
                  <Box
                    sx={{
                      mx: 'auto',
                      width: 40,
                      height: 40,
                      borderRadius: '50%',
                      backgroundColor: alpha('#10b981', 0.1),
                      color: '#059669',
                      fontWeight: 700,
                      fontSize: '1rem',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      mb: 1.5,
                    }}
                  >
                    {item.step}
                  </Box>
                  <Typography variant="body2" sx={{ fontWeight: 600, color: '#0f172a', mb: 0.5 }}>
                    {item.title}
                  </Typography>
                  <Typography variant="caption" sx={{ color: '#64748b', lineHeight: 1.5 }}>
                    {item.desc}
                  </Typography>
                </Box>
              </Grid>
            ))}
          </Grid>
        </CardContent>
      </Card>

      {/* Security Note */}
      <Alert
        severity="info"
        sx={{
          mt: 3,
          backgroundColor: alpha('#3b82f6', 0.05),
          borderColor: alpha('#3b82f6', 0.2),
          '& .MuiAlert-icon': { color: '#3b82f6' },
        }}
      >
        <Typography variant="body2">
          <strong>Безопасность:</strong> APK-файл подписан релизным ключом организации Inspectra.
          Если ранее была установлена версия 3.0.x, удалите её перед установкой 3.2.0 —
          у версий 3.0.x была другая подпись.
        </Typography>
      </Alert>
    </Box>
  );
}
