import { useState, useMemo } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  Paper,
  Typography,
  Box,
  FormControlLabel,
  Switch,
  TextField,
  Button,
  Divider,
  Alert,
  CircularProgress,
} from '@mui/material';
import {
  Save as SaveIcon,
  Web as WebIcon,
  MobileFriendly as MobileIcon,
  Assessment as ReportIcon,
  Notifications as NotificationsIcon,
} from '@mui/icons-material';
import { useSettings, useUpdateSettingsBulk } from '@/hooks/useSettings';
import PageHeader from '@/components/PageHeader';
import { Tune as TuneIcon } from '@mui/icons-material';

// ── Символическая метаданные настроек ──────────────────────────────────

const SETTINGS_SECTIONS = [
  {
    title: 'Веб-интерфейс',
    icon: <WebIcon fontSize="small" />,
    keys: ['web_inspection_creation', 'data_quality_rating'],
  },
  {
    title: 'Отчётность',
    icon: <ReportIcon fontSize="small" />,
    keys: ['auto_generate_acts', 'weekly_pptx_reports'],
  },
  {
    title: 'Мобильное приложение',
    icon: <MobileIcon fontSize="small" />,
    keys: ['mobile_sync_batch_size', 'mobile_sync_interval_minutes', 'mobile_sync_max_retries'],
  },
];

const SECTION_LABELS: Record<string, string> = {
  web_inspection_creation: 'Создавать инспекции из веба',
  data_quality_rating: 'Оценка качества данных',
  auto_generate_acts: 'Автогенерация актов',
  weekly_pptx_reports: 'Еженедельные PPTX-отчёты',
  mobile_sync_batch_size: 'Batch size синхронизации',
  mobile_sync_interval_minutes: 'Интервал синхронизации (мин)',
  mobile_sync_max_retries: 'Max retry count',
};

const SECTION_DESCRIPTIONS: Record<string, string> = {
  web_inspection_creation: 'Показывает кнопку «Новая инспекция» на InspectionsPage',
  data_quality_rating: 'Включить оценку качества заполненных инспекций',
  auto_generate_acts: 'Автоматически генерировать DOCX акт при submit инспекции',
  weekly_pptx_reports: 'Автоматически генерировать еженедельные презентации',
  mobile_sync_batch_size: 'Количество записей в одном батче при sync',
  mobile_sync_interval_minutes: 'Интервал background sync мобильного приложения',
  mobile_sync_max_retries: 'Максимальное количество попыток при ошибке sync',
};

function isBooleanSetting(key: string): boolean {
  return ['web_inspection_creation', 'data_quality_rating', 'auto_generate_acts', 'weekly_pptx_reports'].includes(key);
}

function isNumberSetting(key: string): boolean {
  return ['mobile_sync_batch_size', 'mobile_sync_interval_minutes', 'mobile_sync_max_retries'].includes(key);
}

// ── ToggleSetting ─────────────────────────────────────────────────────

function ToggleSetting({
  keyName,
  value,
  onChange,
}: {
  keyName: string;
  value: boolean;
  onChange: (key: string, val: boolean) => void;
}) {
  return (
    <Box sx={{ mb: 2 }}>
      <FormControlLabel
        control={
          <Switch
            checked={Boolean(value)}
            onChange={(e) => onChange(keyName, e.target.checked)}
            name={keyName}
          />
        }
        label={
          <Box>
            <Typography variant="body2" sx={{ fontWeight: 500 }}>
              {SECTION_LABELS[keyName] || keyName}
            </Typography>
            <Typography variant="caption" color="text.secondary">
              {SECTION_DESCRIPTIONS[keyName] || ''}
            </Typography>
          </Box>
        }
        sx={{ width: '100%', m: 0 }}
      />
    </Box>
  );
}

// ── NumberSetting ─────────────────────────────────────────────────────

function NumberSetting({
  keyName,
  value,
  onChange,
  min = 1,
  max = 1000,
}: {
  keyName: string;
  value: number;
  onChange: (key: string, val: number) => void;
  min?: number;
  max?: number;
}) {
  return (
    <Box sx={{ mb: 2 }}>
      <TextField
        label={SECTION_LABELS[keyName] || keyName}
        type="number"
        value={Number(value) || min}
        onChange={(e) => {
          const v = parseInt(e.target.value, 10);
          if (!isNaN(v) && v >= min && v <= max) {
            onChange(keyName, v);
          }
        }}
        fullWidth
        size="small"
        inputProps={{ min, max, step: 1 }}
        helperText={SECTION_DESCRIPTIONS[keyName] || ''}
      />
    </Box>
  );
}

// ── SettingsSection ───────────────────────────────────────────────────

function SettingsSection({
  title,
  icon,
  settingsByKey,
  keys,
  values,
  onChange,
}: {
  title: string;
  icon: React.ReactNode;
  settingsByKey: Record<string, SystemSetting>;
  keys: string[];
  values: Record<string, boolean | number>;
  onChange: (key: string, val: boolean | number) => void;
}) {
  return (
    <Paper sx={{ borderRadius: 3, overflow: 'hidden', mb: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
      <Box
        sx={{
          px: 2,
          py: 1.5,
          display: 'flex',
          alignItems: 'center',
          gap: 1,
          background: 'linear-gradient(135deg, #f0f5ff 0%, #f8fafc 100%)',
          borderBottom: '1px solid #e2e8f0',
        }}
      >
        {icon}
        <Typography variant="subtitle1" sx={{ fontWeight: 600 }}>
          {title}
        </Typography>
      </Box>
      <Divider />
      <Box sx={{ p: 2 }}>
        {keys.map((key) => {
          const setting = settingsByKey[key];
          const val = values[key] ?? (setting?.value as any);

          if (isBooleanSetting(key)) {
            return <ToggleSetting key={key} keyName={key} value={Boolean(val)} onChange={onChange} />;
          }
          if (isNumberSetting(key)) {
            return <NumberSetting key={key} keyName={key} value={Number(val)} onChange={onChange} />;
          }
          return null;
        })}
      </Box>
    </Paper>
  );
}

// ── Main Page ─────────────────────────────────────────────────────────

export default function SettingsPage() {
  const navigate = useNavigate();
  const { data: settings, isLoading, error } = useSettings();
  const updateBulk = useUpdateSettingsBulk();
  const [saving, setSaving] = useState(false);
  const [saveError, setSaveError] = useState<string | null>(null);
  const [saveSuccess, setSaveSuccess] = useState(false);

  // Local state — какие значения сейчас «на экране»
  const [draftValues, setDraftValues] = useState<Record<string, boolean | number>>({});

  // Инициализация при загрузке
  useMemo(() => {
    if (!settings) return;
    const map: Record<string, boolean | number> = {};
    for (const s of settings) {
      map[s.key] = s.value as boolean | number;
    }
    setDraftValues(map);
  }, [settings]);

  const handleChange = (key: string, value: boolean | number) => {
    setDraftValues((prev) => ({ ...prev, [key]: value }));
  };

  const handleSave = async () => {
    setSaveError(null);
    setSaveSuccess(false);
    setSaving(true);

    try {
      const updates = Object.entries(draftValues).map(([key, value]) => ({
        key,
        value,
      }));
      await updateBulk.mutateAsync(updates);
      setSaveSuccess(true);
      setTimeout(() => setSaveSuccess(false), 3000);
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка при сохранении';
      setSaveError(message);
    } finally {
      setSaving(false);
    }
  };

  const allKeys = SETTINGS_SECTIONS.flatMap((s) => s.keys);
  const hasChanges = Object.keys(draftValues).length > 0;

  if (isLoading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
        <CircularProgress />
      </Box>
    );
  }

  if (error) {
    return (
      <Box>
        <Alert severity="error">Ошибка загрузки настроек</Alert>
      </Box>
    );
  }

  const settingsByKey: Record<string, SystemSetting> = {};
  for (const s of settings || []) {
    settingsByKey[s.key] = s;
  }

  return (
    <Box>
      <PageHeader
        icon={<TuneIcon sx={{ fontSize: 32 }} />}
        title="Настройки"
        subtitle="Конфигурация веб-интерфейса, отчётности и мобильного приложения."
        action={
          <Button
            variant="contained"
            startIcon={saving ? <CircularProgress size={20} /> : <SaveIcon />}
            onClick={handleSave}
            disabled={!hasChanges || saving}
            sx={{
              background: 'linear-gradient(135deg, rgba(255,255,255,0.25) 0%, rgba(255,255,255,0.05) 100%)',
              color: '#fff',
              border: '1px solid rgba(255,255,255,0.5)',
              '&:hover': { bgcolor: 'rgba(255,255,255,0.15)' },
            }}
          >
            Сохранить
          </Button>
        }
      />

      {/* Status messages */}
      {saveSuccess && (
        <Alert severity="success" sx={{ mb: 2 }}>
          Настройки успешно сохранены
        </Alert>
      )}
      {saveError && (
        <Alert severity="error" sx={{ mb: 2 }}>
          {saveError}
        </Alert>
      )}

      <Paper
        elevation={0}
        sx={{
          p: 2,
          mb: 3,
          borderRadius: 3,
          border: '1px solid #e2e8f0',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 2,
          flexWrap: 'wrap',
        }}
      >
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5 }}>
          <NotificationsIcon color="primary" />
          <Box>
            <Typography variant="subtitle1" sx={{ fontWeight: 600 }}>
              Уведомления
            </Typography>
            <Typography variant="body2" color="text.secondary">
              События, каналы доставки и получатели с учётом ролей и зон видимости.
            </Typography>
          </Box>
        </Box>
        <Button variant="contained" onClick={() => navigate('/settings/notifications')}>
          Настроить уведомления
        </Button>
      </Paper>

      {/* Sections */}
      {SETTINGS_SECTIONS.map((section) => (
        <SettingsSection
          key={section.title}
          title={section.title}
          icon={section.icon}
          settingsByKey={settingsByKey}
          keys={section.keys}
          values={draftValues}
          onChange={handleChange}
        />
      ))}

      {/* Debug — показать все ключи */}
      <Typography variant="caption" color="text.disabled" sx={{ display: 'block', mt: 2 }}>
        Known keys: {allKeys.join(', ')}
      </Typography>
    </Box>
  );
}

// ── Type augmentation (временно, пока нет глобальных типов) ───────────

interface SystemSetting {
  id: string;
  key: string;
  value: boolean | number | string | object;
  setting_type: string;
  created_at: string | null;
  updated_at: string | null;
}
