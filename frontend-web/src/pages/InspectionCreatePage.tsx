import { useState, useEffect, useCallback } from 'react';
import {
  Box,
  Typography,
  Paper,
  Button,
  Alert,
  CircularProgress,
  Grid,
  Checkbox,
  FormControl,
  InputLabel,
  Select,
  MenuItem,
  SelectChangeEvent,
  TextField,
  FormHelperText,
} from '@mui/material';
import {
  ArrowBack as ArrowBackIcon,
  Add as AddIcon,
} from '@mui/icons-material';
import { useNavigate } from 'react-router-dom';
import { createInspection } from '@/api/inspections';
import { getDepartments, type EnterpriseItem, type DepartmentItem } from '@/api/organizations';
import { getChecklistTypes } from '@/api/checklistTypes';
import type { ChecklistTypeEntity } from '@/types/checklist';
import { authStore } from '@/stores/authStore';
import { useRefreshOnFocus } from '@/hooks/useRefreshOnFocus';

const CHECKLIST_TYPE_LABELS: Record<string, string> = {
  repair: 'Ремонтное',
  hot_work: 'Открытый огонь',
  work_at_height: 'На высоте',
  gas_dangerous: 'Газоопасные',
  earth_work: 'Земляные работы',
  lifting: 'Грузоподъёмные',
  electrical: 'Электробезопасность',
  workspace: 'Рабочее место',
};

// Dangerous works = all types except workspace
const DANGEROUS_WORK_CODES = [
  'repair',
  'hot_work',
  'work_at_height',
  'gas_dangerous',
  'earth_work',
  'lifting',
  'electrical',
];

export default function InspectionCreatePage() {
  const navigate = useNavigate();
  const { user } = authStore();
  const [loading, setLoading] = useState(true);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState(false);

  // Data lists
  const [enterprises, setEnterprises] = useState<EnterpriseItem[]>([]);
  const [departments, setDepartments] = useState<DepartmentItem[]>([]);
  const [checklistTypes, setChecklistTypes] = useState<ChecklistTypeEntity[]>([]);

  // Form state
  const [enterpriseId, setEnterpriseId] = useState<string>('');
  const [departmentId, setDepartmentId] = useState<string>('');
  const [selectedChecklistTypes, setSelectedChecklistTypes] = useState<string[]>([]);
  const [workplace, setWorkplace] = useState('');

  // Load data
  const loadLookups = useCallback(async (showLoading = true) => {
    try {
      if (showLoading) {
        setLoading(true);
        setError(null);
      }

      // Load enterprises
      try {
        const resp = await fetch('/api/v1/enterprises/', {
          headers: { Authorization: `Bearer ${authStore.getState().accessToken}` },
        });
        if (resp.ok) {
          const data = await resp.json();
          setEnterprises(Array.isArray(data) ? data : (data.items || []));
        }
      } catch {
        // Ignore
      }

      // Load checklist types
      try {
        const types = await getChecklistTypes();
        setChecklistTypes(types);
      } catch {
        // Ignore
      }
    } catch (err: unknown) {
      setError(err instanceof Error ? err.message : 'Ошибка загрузки данных');
    } finally {
      if (showLoading) setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadLookups();
  }, [loadLookups]);

  useRefreshOnFocus(() => loadLookups(false));

  // Load departments when enterprise changes
  useEffect(() => {
    let cancelled = false;
    if (!enterpriseId) {
      if (!cancelled) setDepartments([]);
      return;
    }
    (async () => {
      try {
        const depts = await getDepartments(enterpriseId);
        if (!cancelled) setDepartments(depts);
      } catch {
        // Ignore
      }
    })();
    return () => { cancelled = true; };
  }, [enterpriseId]);

  const handleEnterpriseChange = (e: SelectChangeEvent) => {
    setEnterpriseId(e.target.value);
    setDepartmentId('');
  };

  const handleChecklistTypeChange = (code: string) => {
    setSelectedChecklistTypes((prev) =>
      prev.includes(code) ? prev.filter((c) => c !== code) : [...prev, code]
    );
  };

  const handleSubmit = async () => {
    setError(null);
    setSuccess(false);

    if (!enterpriseId) {
      setError('Выберите предприятие');
      return;
    }

    setSubmitting(true);
    try {
      const data = await createInspection({
        enterprise_id: enterpriseId,
        department_id: departmentId || undefined,
        checklist_types:
          selectedChecklistTypes.length > 0
            ? selectedChecklistTypes
            : ['workspace'],
        workplace: workplace || undefined,
      });
      setSuccess(true);
      setTimeout(() => {
        navigate(`/inspections/${data.id}`);
      }, 500);
    } catch (err: unknown) {
      setError(err instanceof Error ? err.message : 'Ошибка создания инспекции');
    } finally {
      setSubmitting(false);
    }
  };

  if (loading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
        <CircularProgress />
      </Box>
    );
  }

  const currentInspectorName = user?.full_name || user?.email || '—';

  return (
    <Box>
      {/* Header */}
      <Box sx={{ display: 'flex', alignItems: 'center', gap: 2, mb: 3 }}>
        <Button
          startIcon={<ArrowBackIcon />}
          onClick={() => navigate('/inspections')}
          size="small"
        >
          Назад
        </Button>
        <Typography variant="h5" sx={{ fontWeight: 600 }}>
          Новая инспекция
        </Typography>
      </Box>

      {/* Alerts */}
      {error && (
        <Alert severity="error" sx={{ mb: 2 }} onClose={() => setError(null)}>
          {error}
        </Alert>
      )}
      {success && (
        <Alert severity="success" sx={{ mb: 2 }}>
          Инспекция создана. Перенаправление...
        </Alert>
      )}

      <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
        <Box sx={{ p: 3 }}>
          <Grid container spacing={3}>
            {/* Inspector (readonly) */}
            <Grid item xs={12} md={6}>
              <TextField
                fullWidth
                label="Инспектор"
                value={currentInspectorName}
                InputProps={{ readOnly: true }}
                disabled
                helperText="Инспектор определяется автоматически из вашего аккаунта"
              />
            </Grid>

            {/* Enterprise */}
            <Grid item xs={12} md={6}>
              <FormControl fullWidth required>
                <InputLabel>Предприятие</InputLabel>
                <Select
                  value={enterpriseId}
                  label="Предприятие"
                  onChange={handleEnterpriseChange}
                  disabled={submitting}
                >
                  <MenuItem value="">Не выбрано</MenuItem>
                  {enterprises.map((ent) => (
                    <MenuItem key={ent.id} value={ent.id}>
                      {ent.name}
                    </MenuItem>
                  ))}
                </Select>
              </FormControl>
            </Grid>

            {/* Department */}
            <Grid item xs={12} md={6}>
              <FormControl fullWidth>
                <InputLabel>Подразделение</InputLabel>
                <Select
                  value={departmentId}
                  label="Подразделение"
                  onChange={(e) => setDepartmentId(e.target.value)}
                  disabled={submitting || !enterpriseId}
                >
                  <MenuItem value="">Не выбрано</MenuItem>
                  {departments.map((dept) => (
                    <MenuItem key={dept.id} value={dept.id}>
                      {dept.name}
                    </MenuItem>
                  ))}
                </Select>
              </FormControl>
            </Grid>

            {/* Workplace */}
            <Grid item xs={12} md={6}>
              <TextField
                fullWidth
                label="Место производства работ"
                value={workplace}
                onChange={(e) => setWorkplace(e.target.value)}
                placeholder="Например: Цех №2, линия 5"
                disabled={submitting}
                multiline
                maxRows={3}
              />
            </Grid>

            {/* Dangerous works checklist types */}
            <Grid item xs={12}>
              <Typography variant="subtitle2" sx={{ mb: 1, fontWeight: 600 }}>
                Работы повышенной опасности
              </Typography>
              <FormHelperText sx={{ mb: 1, fontSize: '0.8rem' }}>
                Отметьте виды работ, которые будут проводиться. Если ничего не выбрано,
                будет создан один чек-лист «Рабочее место».
              </FormHelperText>
              <Box
                sx={{
                  display: 'grid',
                  gridTemplateColumns: { xs: '1fr', sm: 'repeat(2, 1fr)', md: 'repeat(3, 1fr)' },
                  gap: 1,
                  p: 2,
                  border: '1px solid #e0e0e0',
                  borderRadius: 1,
                }}
              >
                {checklistTypes
                  .filter((ct) => DANGEROUS_WORK_CODES.includes(ct.code))
                  .map((type) => (
                    <Box
                      key={type.id}
                      sx={{
                        display: 'flex',
                        alignItems: 'center',
                        gap: 1,
                        p: 1,
                        borderRadius: 1,
                        backgroundColor: selectedChecklistTypes.includes(type.code) ? '#e3f2fd' : 'transparent',
                        cursor: 'pointer',
                        '&:hover': { backgroundColor: '#f5f5f5' },
                      }}
                      onClick={() => handleChecklistTypeChange(type.code)}
                    >
                      <Checkbox
                        checked={selectedChecklistTypes.includes(type.code)}
                        onChange={() => handleChecklistTypeChange(type.code)}
                        size="small"
                      />
                      <Typography variant="body2">{CHECKLIST_TYPE_LABELS[type.code] || type.name}</Typography>
                    </Box>
                  ))}
              </Box>
            </Grid>
          </Grid>

          {/* Actions */}
          <Box sx={{ display: 'flex', justifyContent: 'flex-end', gap: 1, mt: 3 }}>
            <Button
              variant="outlined"
              onClick={() => navigate('/inspections')}
              disabled={submitting}
            >
              Отмена
            </Button>
            <Button
              variant="contained"
              startIcon={submitting ? <CircularProgress size={20} /> : <AddIcon />}
              onClick={handleSubmit}
              disabled={submitting}
              sx={{
                background: `linear-gradient(135deg, #1976d2 0%, #1565c0 100%)`,
              }}
            >
              {submitting ? 'Создание...' : 'Создать инспекцию'}
            </Button>
          </Box>
        </Box>
      </Paper>
    </Box>
  );
}
