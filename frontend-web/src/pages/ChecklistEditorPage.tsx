import { useState, useEffect } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import {
  Box,
  Paper,
  Typography,
  TextField,
  MenuItem,
  Switch,
  FormControlLabel,
  Button,
  IconButton,
  Divider,
  Alert,
  Grid,
  Card,
  CardHeader,
  CardContent,
  Collapse,
  Checkbox,
  FormControl,
  Select,
  InputLabel,
  FormHelperText,
} from '@mui/material';
import {
  Add as AddIcon,
  Delete as DeleteIcon,
  ChevronRight as ChevronRightIcon,
  ChevronLeft as ChevronLeftIcon,
  Save as SaveIcon,
  ListAlt as ListAltIcon,
} from '@mui/icons-material';
import {
  getChecklistById,
  getChecklists,
  createChecklist,
  updateChecklist,
} from '@/api/checklists';
import { getChecklistTypes } from '@/api/checklistTypes';
import { useSafetyRules } from '@/hooks/useChecklists';
import type {
  Checklist,
  ChecklistSection,
  ChecklistItem,
  NormativeRef,
  ChecklistCreate,
} from '@/types/checklist';
import {
  AUTO_ANSWER_OPTIONS,
  TRIGGER_ANSWER_OPTIONS,
  decodeAutoAnswer,
  encodeAutoAnswer,
  validateTemplateDependencies,
} from '@/utils/checklistDependencies';
import PageHeader from '@/components/PageHeader';

let clientIdCounter = 0;
function newClientId(): string {
  if (typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function') {
    return crypto.randomUUID();
  }
  clientIdCounter += 1;
  return `item-${Date.now()}-${clientIdCounter}`;
}

interface ItemDependencyData {
  trigger_client_item_id: string;
  trigger_status: string;
  auto_status: 'pass' | 'fail' | 'na';
  auto_na_subtype: 'not_required' | 'no_data' | 'cannot_check' | null;
}

// Local create types (not exported from @/types/checklist)
interface ChecklistSectionCreate {
  name: string;
  order_index: number;
  description?: string | null;
  items?: ChecklistItemCreate[];
}

interface ChecklistItemCreate {
  question: string;
  order_index: number;
  category: string | null;
  normative_refs?: NormativeRefCreate[];
  flags?: ItemFlagsCreate;
  time_estimate?: TimeEstimateCreate;
  client_item_id: string;
  dependencies?: ItemDependencyData[];
  isNew?: boolean;
  isExpanded?: boolean;
}

interface NormativeRefCreate {
  normative_doc: string;
  normative_clause: string;
  normative_text?: string | null;
}

interface ItemFlagsCreate {
  stop_work: boolean;
  gross_violation: boolean;
  safety_rule_id: string | null | undefined;
  photo_required_yes: boolean;
  photo_required_no: boolean;
  allow_na: boolean;
}

interface TimeEstimateCreate {
  estimated_seconds: number;
  weight: number;
}

interface GlobalSafetyRule {
  id: string;
  name: string;
  code: string;
  description: string | null;
  is_active: boolean;
  order_index: number;
  created_at: string;
  updated_at: string;
}

type SectionData = ChecklistSectionCreate & {
  isNew?: boolean;
  isExpanded?: boolean;
};

type ItemData = ChecklistItemCreate & {
  isNew?: boolean;
  isExpanded?: boolean;
};

type FlagsData = Omit<ItemFlagsCreate, 'safety_rule_id'> & {
  safety_rule_id: string | null;
};

function emptySection(index: number): SectionData {
  return {
    name: '',
    order_index: index,
    description: '',
    items: [],
    isNew: true,
    isExpanded: false,
  };
}

function emptyItem(index: number): ItemData {
  return {
    question: '',
    order_index: index,
    category: null,
    normative_refs: [],
    flags: {
      stop_work: false,
      gross_violation: false,
      safety_rule_id: null,
      photo_required_yes: false,
      photo_required_no: false,
      allow_na: false,
    },
    time_estimate: {
      estimated_seconds: 15,
      weight: 1.0,
    },
    client_item_id: newClientId(),
    dependencies: [],
    isNew: true,
    isExpanded: false,
  };
}

function emptyNormativeRef(): NormativeRefCreate {
  return {
    normative_doc: '',
    normative_clause: '',
    normative_text: '',
  };
}

export default function ChecklistEditorPage() {
  const { id } = useParams<{ id?: string }>();
  const navigate = useNavigate();
  const isEdit = !!id;

  // Checklist types from API
  const [checklistTypes, setChecklistTypes] = useState<{ value: string; label: string }[]>([]);

  // Form state
  const [name, setName] = useState('');
  const [type, setType] = useState<string>('workspace');
  const [isActive, setIsActive] = useState(true);
  const [enterpriseId, setEnterpriseId] = useState<string>('');
  const [sections, setSections] = useState<SectionData[]>([]);

  // UI state
  const [loading, setLoading] = useState(false);
  const [fetching, setFetching] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  // Load safety rules for dropdown
  const { data: safetyRules = [] } = useSafetyRules(true);

  // Load checklist types from API
  useEffect(() => {
    getChecklistTypes({ is_active: true })
      .then((types) => {
        const mapped = types.map((t: any) => ({
          value: t.code,
          label: t.name,
        }));
        setChecklistTypes(mapped);
      })
      .catch(() => {
        // Fallback to empty - will show empty dropdown
      });
  }, []);

  // Fetch existing checklist for edit
  useEffect(() => {
    if (isEdit && id) {
      setFetching(true);
      getChecklistById(id)
        .then((cl: Checklist) => {
          setName(cl.name);
          setType(cl.type);
          setIsActive(cl.is_active);
          setEnterpriseId(cl.enterprise_id || '');
          if (cl.sections && cl.sections.length > 0) {
            const idToClientId: Record<string, string> = {};
            const itemByClientId = new Map<string, ItemData>();
            const loadedSections: SectionData[] = cl.sections.map((s: ChecklistSection) => ({
              name: s.name,
              order_index: s.order_index,
              description: s.description || '',
              items: (s.items || []).map((item: ChecklistItem) => {
                const clientId = newClientId();
                idToClientId[item.id] = clientId;
                const itemData: ItemData = {
                  question: item.question,
                  order_index: item.order_index,
                  category: item.category,
                  normative_refs: (item.normative_refs || []).map((ref: NormativeRef) => ({
                    normative_doc: ref.normative_doc,
                    normative_clause: ref.normative_clause,
                    normative_text: ref.normative_text || '',
                  })),
                  flags: item.flags
                    ? ({
                        stop_work: (item.flags as any).stop_work ?? false,
                        gross_violation: (item.flags as any).gross_violation ?? false,
                        safety_rule_id: (item.flags as any).safety_rule_id || (item.flags as any).safety_rule || null,
                        photo_required_yes: (item.flags as any).photo_required_yes ?? (item.flags as any).photo_required ?? false,
                        photo_required_no: (item.flags as any).photo_required_no ?? false,
                        allow_na: (item.flags as any).allow_na ?? false,
                      } as ItemFlagsCreate)
                    : {
                        stop_work: false,
                        gross_violation: false,
                        safety_rule_id: null,
                        photo_required_yes: false,
                        photo_required_no: false,
                        allow_na: false,
                      },
                  time_estimate: item.time_estimate
                    ? {
                        estimated_seconds: item.time_estimate.estimated_seconds,
                        weight: item.time_estimate.weight,
                      }
                    : {
                        estimated_seconds: 15,
                        weight: 1.0,
                      },
                  client_item_id: clientId,
                  dependencies: [],
                  isNew: false,
                  isExpanded: false,
                };
                itemByClientId.set(clientId, itemData);
                return itemData;
              }),
              isNew: false,
              isExpanded: false,
            }));

            for (const dep of cl.dependencies || []) {
              const dependentClient = idToClientId[dep.dependent_item_id];
              const triggerClient = idToClientId[dep.trigger_item_id];
              if (!dependentClient || !triggerClient) continue;
              const item = itemByClientId.get(dependentClient);
              if (item) {
                item.dependencies = [
                  ...(item.dependencies || []),
                  {
                    trigger_client_item_id: triggerClient,
                    trigger_status: dep.trigger_status || 'fail',
                    auto_status: dep.auto_status,
                    auto_na_subtype: dep.auto_na_subtype ?? null,
                  },
                ];
              }
            }
            setSections(loadedSections);
          } else {
            setSections([emptySection(0)]);
          }
        })
        .catch((err) => {
          setError(err.message || 'Ошибка загрузки шаблона');
        })
        .finally(() => setFetching(false));
    } else {
      setSections([emptySection(0)]);
    }
  }, [isEdit, id]);

  const handleAddSection = () => {
    const newSection = emptySection(sections.length);
    setSections([...sections, newSection]);
  };

  const handleRemoveSection = (sectionIndex: number) => {
    const removed = sections[sectionIndex];
    const removedIds = new Set(
      (removed?.items || []).map((it) => it.client_item_id),
    );
    const newSections = sections
      .filter((_, i) => i !== sectionIndex)
      .map((s) => ({
        ...s,
        items: (s.items || []).map((it) => ({
          ...it,
          dependencies: (it.dependencies || []).filter(
            (d) => !removedIds.has(d.trigger_client_item_id),
          ),
        })),
      }));
    newSections.forEach((s, i) => {
      s.order_index = i;
    });
    setSections(newSections);
  };

  const handleSectionChange = (sectionIndex: number, field: keyof SectionData, value: string | number) => {
    const newSections = [...sections];
    (newSections[sectionIndex] as any)[field] = value;
    setSections(newSections);
  };

  const handleToggleSection = (sectionIndex: number) => {
    const newSections = [...sections];
    newSections[sectionIndex].isExpanded = !newSections[sectionIndex].isExpanded;
    setSections(newSections);
  };

  const handleAddItem = (sectionIndex: number) => {
    const newSections = [...sections];
    const section = newSections[sectionIndex];
    const newItem = emptyItem((section.items?.length || 0));
    if (!section.items) {
      section.items = [];
    }
    section.items = [...section.items, newItem];
    setSections(newSections);
  };

  const handleRemoveItem = (sectionIndex: number, itemIndex: number) => {
    const removedId = sections[sectionIndex]?.items?.[itemIndex]?.client_item_id;
    const newSections = sections.map((section, si) => {
      if (si !== sectionIndex) {
        if (!removedId) return section;
        return {
          ...section,
          items: (section.items || []).map((it) => ({
            ...it,
            dependencies: (it.dependencies || []).filter(
              (d) => d.trigger_client_item_id !== removedId,
            ),
          })),
        };
      }
      const items = (section.items || [])
        .filter((_, i) => i !== itemIndex)
        .map((it, i) => ({
          ...it,
          order_index: i,
          dependencies: (it.dependencies || []).filter(
            (d) => d.trigger_client_item_id !== removedId,
          ),
        }));
      return { ...section, items };
    });
    setSections(newSections);
  };

  const handleItemChange = (sectionIndex: number, itemIndex: number, field: keyof ItemData, value: string | number | null) => {
    const newSections = [...sections];
    const section = newSections[sectionIndex];
    const item = section.items?.[itemIndex];
    if (item) {
      (item as unknown as Record<string, unknown>)[field] = value;
    }
    setSections(newSections);
  };

  const handleToggleItem = (sectionIndex: number, itemIndex: number) => {
    const newSections = [...sections];
    const section = newSections[sectionIndex];
    const item = section.items?.[itemIndex];
    if (item) {
      item.isExpanded = !item.isExpanded;
    }
    setSections(newSections);
  };

  const handleFlagsChange = (
    sectionIndex: number,
    itemIndex: number,
    field: keyof FlagsData,
    value: boolean | string | null
  ) => {
    const newSections = [...sections];
    const section = newSections[sectionIndex];
    const item = section.items?.[itemIndex];
    if (!item) return;

    // Создаём flags, если их ещё нет
    if (!item.flags) {
      item.flags = {
        stop_work: false,
        gross_violation: false,
        safety_rule_id: null,
        photo_required_yes: false,
        photo_required_no: false,
        allow_na: false,
      };
    }

    if (field === 'safety_rule_id') {
      // Если выбрано правило безопасности — автоматически stop_work = true
      // Если снято — сбрасываем stop_work и safety_rule_id
      item.flags.safety_rule_id = value as string | null;
      if (value) {
        item.flags.stop_work = true;
      } else {
        item.flags.stop_work = false;
      }
    } else if (field === 'stop_work' && value === false) {
      // Если снимаем stop_work — нужно проверить, есть ли safety_rule
      if (item.flags.safety_rule_id) {
        // Нельзя снять stop_work, если выбрано правило безопасности
        return;
      }
      item.flags.stop_work = false as unknown as boolean;
    } else {
      (item.flags as unknown as Record<string, unknown>)[field] = value;
    }
    setSections(newSections);
  };

  const handleAddDependency = (sectionIndex: number, itemIndex: number) => {
    setSections((prev) =>
      prev.map((section, si) =>
        si !== sectionIndex
          ? section
          : {
              ...section,
              items: (section.items || []).map((item, ii) =>
                ii !== itemIndex
                  ? item
                  : {
                      ...item,
                      dependencies: [
                        ...(item.dependencies || []),
                        {
                          trigger_client_item_id: '',
                          trigger_status: 'fail',
                          auto_status: 'na',
                          auto_na_subtype: 'no_data',
                        } as ItemDependencyData,
                      ],
                    },
              ),
            },
      ),
    );
  };

  const handleRemoveDependency = (
    sectionIndex: number,
    itemIndex: number,
    dependencyIndex: number,
  ) => {
    setSections((prev) =>
      prev.map((section, si) =>
        si !== sectionIndex
          ? section
          : {
              ...section,
              items: (section.items || []).map((item, ii) =>
                ii !== itemIndex
                  ? item
                  : {
                      ...item,
                      dependencies: (item.dependencies || []).filter(
                        (_, di) => di !== dependencyIndex,
                      ),
                    },
              ),
            },
      ),
    );
  };

  const handleDependencyChange = (
    sectionIndex: number,
    itemIndex: number,
    dependencyIndex: number,
    field: 'trigger_client_item_id' | 'trigger_status' | 'auto_answer',
    value: string,
  ) => {
    setSections((prev) =>
      prev.map((section, si) =>
        si !== sectionIndex
          ? section
          : {
              ...section,
              items: (section.items || []).map((item, ii) =>
                ii !== itemIndex
                  ? item
                  : {
                      ...item,
                      dependencies: (item.dependencies || []).map((dep, di) => {
                        if (di !== dependencyIndex) return dep;
                        if (field === 'trigger_client_item_id') {
                          return { ...dep, trigger_client_item_id: value };
                        }
                        if (field === 'trigger_status') {
                          return { ...dep, trigger_status: value };
                        }
                        const decoded = decodeAutoAnswer(value);
                        return { ...dep, ...decoded };
                      }),
                    },
              ),
            },
      ),
    );
  };

  const handleAddNormativeRef = (sectionIndex: number, itemIndex: number) => {
    const newSections = [...sections];
    const section = newSections[sectionIndex];
    const item = section.items?.[itemIndex];
    if (item) {
      if (!item.normative_refs) item.normative_refs = [];
      item.normative_refs = [...item.normative_refs, emptyNormativeRef()];
    }
    setSections(newSections);
  };

  const handleRemoveNormativeRef = (sectionIndex: number, itemIndex: number, refIndex: number) => {
    const newSections = [...sections];
    const section = newSections[sectionIndex];
    const item = section.items?.[itemIndex];
    if (item && item.normative_refs) {
      item.normative_refs = item.normative_refs.filter((_, i) => i !== refIndex);
    }
    setSections(newSections);
  };

  const handleNormativeRefChange = (
    sectionIndex: number,
    itemIndex: number,
    refIndex: number,
    field: keyof NormativeRefCreate,
    value: string
  ) => {
    const newSections = [...sections];
    const section = newSections[sectionIndex];
    const item = section.items?.[itemIndex];
    if (item && item.normative_refs) {
      (item.normative_refs[refIndex] as unknown as Record<string, unknown>)[field] = value;
    }
    setSections(newSections);
  };

  const validateForm = (): boolean => {
    if (!name.trim()) {
      setError('Введите название шаблона');
      return false;
    }
    for (let si = 0; si < sections.length; si++) {
      const section = sections[si];
      if (!section.name.trim()) {
        setError(`Раздел ${si + 1}: введите название раздела`);
        return false;
      }
      if (!section.items || section.items.length === 0) {
        setError(`Раздел "${section.name || si + 1}": добавьте хотя бы один пункт`);
        return false;
      }
      for (let ii = 0; ii < section.items.length; ii++) {
        const item = section.items[ii];
        if (!item.question.trim()) {
          setError(`Раздел "${section.name}", пункт ${ii + 1}: введите вопрос`);
          return false;
        }
        if (!item.normative_refs || item.normative_refs.length === 0) {
          setError(`Раздел "${section.name}", пункт "${item.question?.slice(0, 30) || 'без названия'}": добавьте нормативную ссылку`);
          return false;
        }
        for (const ref of item.normative_refs) {
          if (!ref.normative_doc.trim()) {
            setError(`Раздел "${section.name}", пункт "${item.question?.slice(0, 30)}": укажите документ`);
            return false;
          }
          if (!ref.normative_clause.trim()) {
            setError(`Раздел "${section.name}", пункт "${item.question?.slice(0, 30)}": укажите пункт документа`);
            return false;
          }
        }
        for (const dep of item.dependencies || []) {
          if (!dep.trigger_client_item_id) {
            setError(`Раздел "${section.name}", пункт "${item.question?.slice(0, 30)}": выберите главный вопрос для зависимости`);
            return false;
          }
        }
      }
    }
    const allDependencies = sections.flatMap((section) =>
      (section.items || []).flatMap((item) =>
        (item.dependencies || []).map((dep) => ({
          trigger_item_id: dep.trigger_client_item_id,
          dependent_item_id: item.client_item_id,
          trigger_status: dep.trigger_status,
          auto_status: dep.auto_status,
          auto_na_subtype: dep.auto_na_subtype,
        })),
      ),
    );
    const dependencyError = validateTemplateDependencies(allDependencies);
    if (dependencyError) {
      setError(dependencyError);
      return false;
    }
    return true;
  };

  const handleSave = async () => {
    if (!validateForm()) return;
    setError(null);
    setLoading(true);

    try {
      const payload = {
        name: name.trim(),
        enterprise_id: enterpriseId || undefined,
        sections: sections.map((s) => ({
          name: s.name.trim(),
          order_index: s.order_index,
          description: s.description?.trim() || undefined,
          items: (s.items || []).map((item) => {
            const itemPayload: ChecklistItemCreate = {
              question: item.question.trim(),
              order_index: item.order_index,
              category: item.category,
              normative_refs: (item.normative_refs || []).map((ref) => ({
                normative_doc: ref.normative_doc.trim(),
                normative_clause: ref.normative_clause.trim(),
                normative_text: ref.normative_text?.trim() || undefined,
              })),
              flags: {
                stop_work: item.flags?.stop_work ?? false,
                gross_violation: item.flags?.gross_violation ?? false,
                safety_rule_id: item.flags?.safety_rule_id || undefined,
                photo_required_yes: item.flags?.photo_required_yes ?? false,
                photo_required_no: item.flags?.photo_required_no ?? false,
                allow_na: item.flags?.allow_na ?? false,
              },
              time_estimate: item.time_estimate
                ? {
                    estimated_seconds: item.time_estimate.estimated_seconds,
                    weight: item.time_estimate.weight,
                  }
                : {
                    estimated_seconds: 15,
                    weight: 1.0,
                  },
              client_item_id: item.client_item_id,
            };
            return itemPayload;
          }),
        })),
        dependencies: sections.flatMap((s) =>
          (s.items || []).flatMap((item) =>
            (item.dependencies || []).map((dep) => ({
              trigger_client_item_id: dep.trigger_client_item_id,
              dependent_client_item_id: item.client_item_id,
              trigger_status: dep.trigger_status,
              auto_status: dep.auto_status,
              auto_na_subtype: dep.auto_na_subtype,
            })),
          ),
        ),
      };

      if (isEdit && id) {
        await updateChecklist(id, { ...payload, type_code: type, is_active: isActive });
        setSuccess('Шаблон обновлён');
      } else {
        await createChecklist({ ...payload, type: type as ChecklistCreate['type'] });
        setSuccess('Шаблон создан');
      }

      // Reload the list immediately after save
      await getChecklists({ limit: 100 });
      // Navigate after listing is updated
      setTimeout(() => navigate('/checklists'), 500);
    } catch (err: unknown) {
      setError(err instanceof Error ? err.message : 'Ошибка сохранения');
    } finally {
      setLoading(false);
    }
  };

  const allItems = sections.flatMap((s, si) =>
    (s.items || []).map((it, ii) => ({
      clientId: it.client_item_id,
      label: `Раздел ${si + 1}, пункт ${ii + 1}${
        it.question ? `: ${it.question.slice(0, 60)}` : ''
      }`,
    })),
  );

  if (fetching) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', alignItems: 'center', minHeight: 400 }}>
        <Typography>Загрузка...</Typography>
      </Box>
    );
  }

  return (
    <Box>
      <PageHeader
        icon={<ListAltIcon sx={{ fontSize: 32 }} />}
        title={isEdit ? 'Редактирование шаблона' : 'Новый шаблон чек-листа'}
        subtitle="Составьте разделы и пункты шаблона, нормативные ссылки и зависимости."
        backText="Назад"
        onBack={() => navigate('/checklists')}
      />

      {error && (
        <Alert severity="error" sx={{ mb: 2 }} onClose={() => setError(null)}>
          {error}
        </Alert>
      )}

      {success && (
        <Alert severity="success" sx={{ mb: 2 }} onClose={() => setSuccess(null)}>
          {success}
        </Alert>
      )}

      {/* Header fields */}
      <Paper sx={{ p: 3, mb: 3, borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
        <Grid container spacing={3}>
          <Grid item xs={12} md={6}>
            <TextField
              fullWidth
              label="Название шаблона"
              value={name}
              onChange={(e) => setName(e.target.value)}
              required
              placeholder="Напр. Огневые работы"
            />
          </Grid>
          <Grid item xs={12} md={3}>
            <FormControl fullWidth>
              <InputLabel>Тип</InputLabel>
              <Select
                value={type}
                label="Тип"
                onChange={(e) => setType(e.target.value)}
              >
                {checklistTypes.map((t) => (
                  <MenuItem key={t.value} value={t.value}>
                    {t.label}
                  </MenuItem>
                ))}
              </Select>
            </FormControl>
          </Grid>
          <Grid item xs={12} md={3}>
            <FormControlLabel
              control={
                <Switch
                  checked={isActive}
                  onChange={(e) => setIsActive(e.target.checked)}
                />
              }
              label="Активен"
            />
          </Grid>
        </Grid>
      </Paper>

      {/* Sections */}
      {sections.map((section, si) => (
        <Paper key={si} sx={{ mb: 3, borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
          <CardHeader
            title={
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                <Typography variant="subtitle1" sx={{ fontWeight: 600 }}>
                  Раздел {si + 1}:
                </Typography>
                <TextField
                  size="small"
                  value={section.name}
                  onChange={(e) => handleSectionChange(si, 'name', e.target.value)}
                  placeholder="Название раздела"
                  sx={{ flexGrow: 1, '& .MuiOutlinedInput-root': { padding: '4px 8px' } }}
                />
                <IconButton
                  size="small"
                  onClick={() => handleToggleSection(si)}
                >
                  {section.isExpanded ? <ChevronRightIcon /> : <ChevronLeftIcon />}
                </IconButton>
                <IconButton
                  size="small"
                  color="error"
                  onClick={() => handleRemoveSection(si)}
                  disabled={sections.length <= 1}
                >
                  <DeleteIcon fontSize="small" />
                </IconButton>
              </Box>
            }
            subheader={section.description}
            sx={{ pb: 1 }}
          />

          <Collapse in={section.isExpanded}>
            <CardContent>
              <TextField
                fullWidth
                size="small"
                label="Описание раздела"
                value={section.description || ''}
                onChange={(e) => handleSectionChange(si, 'description', e.target.value)}
                placeholder="Необязательно"
                sx={{ mb: 2 }}
              />

              <Divider sx={{ mb: 2 }} />

              {/* Items */}
              {(section.items || []).map((item, ii) => (
                <Card key={ii} sx={{ mb: 2, borderRadius: 3, boxShadow: '0 2px 8px rgba(0,0,0,0.08)' }}>
                  <CardHeader
                    title={
                      <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                        <Typography variant="subtitle2">
                          Пункт {ii + 1}
                        </Typography>
                        <TextField
                          size="small"
                          value={item.question}
                          onChange={(e) =>
                            handleItemChange(si, ii, 'question', e.target.value)
                          }
                          placeholder="Текст вопроса"
                          sx={{ flexGrow: 1, ml: 1, '& .MuiOutlinedInput-root': { padding: '4px 8px' } }}
                        />
                        <IconButton
                          size="small"
                          onClick={() => handleToggleItem(si, ii)}
                        >
                          {item.isExpanded ? <ChevronRightIcon /> : <ChevronLeftIcon />}
                        </IconButton>
                        <IconButton
                          size="small"
                          color="error"
                          onClick={() => handleRemoveItem(si, ii)}
                        >
                          <DeleteIcon fontSize="small" />
                        </IconButton>
                      </Box>
                    }
                    sx={{ pb: 1 }}
                  />

                  <Collapse in={item.isExpanded}>
                    <CardContent sx={{ pt: 0, '&:last-child': { pb: 2 } }}>
                      {/* Normative refs */}
                      <Typography variant="subtitle2" sx={{ mb: 1 }}>
                        Нормативные ссылки:
                      </Typography>
                      {(item.normative_refs || []).map((ref, ri) => (
                        <Box key={ri} sx={{ mb: 2, p: 2, bgcolor: '#f5f5f5', borderRadius: 1 }}>
                          <Grid container spacing={2} alignItems="end">
                            <Grid item xs={12} sm={4}>
                              <TextField
                                fullWidth
                                size="small"
                                label="Документ (название/номер)"
                                value={ref.normative_doc}
                                onChange={(e) =>
                                  handleNormativeRefChange(si, ii, ri, 'normative_doc', e.target.value)
                                }
                                placeholder="Напр. ГОСТ 12.3.009-76"
                              />
                            </Grid>
                            <Grid item xs={12} sm={3}>
                              <TextField
                                fullWidth
                                size="small"
                                label="Пункт документа"
                                value={ref.normative_clause}
                                onChange={(e) =>
                                  handleNormativeRefChange(si, ii, ri, 'normative_clause', e.target.value)
                                }
                                placeholder="Напр. п. 5.2.3"
                              />
                            </Grid>
                            <Grid item xs={12} sm={4}>
                              <TextField
                                fullWidth
                                size="small"
                                label="Текст пункта"
                                value={ref.normative_text || ''}
                                onChange={(e) =>
                                  handleNormativeRefChange(si, ii, ri, 'normative_text', e.target.value)
                                }
                                placeholder="Цитата (необязательно)"
                                multiline
                                rows={2}
                              />
                            </Grid>
                            <Grid item xs={12} sm={1}>
                              <IconButton
                                size="small"
                                color="error"
                                onClick={() => handleRemoveNormativeRef(si, ii, ri)}
                              >
                                <DeleteIcon fontSize="small" />
                              </IconButton>
                            </Grid>
                          </Grid>
                        </Box>
                      ))}
                      <Button
                        size="small"
                        startIcon={<AddIcon />}
                        onClick={() => handleAddNormativeRef(si, ii)}
                        sx={{ mb: 2 }}
                      >
                        Добавить ссылку
                      </Button>

                      {/* Flags */}
                      <Typography variant="subtitle2" sx={{ mb: 1 }}>
                        Флаги:
                      </Typography>
                      <Grid container spacing={3}>
                        <Grid item xs={12} md={4}>
                          <FormControlLabel
                            control={
                              <Checkbox
                                checked={item.flags?.stop_work || false}
                                onChange={(e) =>
                                  handleFlagsChange(si, ii, 'stop_work', e.target.checked)
                                }
                                disabled={!!item.flags?.safety_rule_id}
                              />
                            }
                            label="Остановка работ при ответе Нет"
                          />
                        </Grid>
                        <Grid item xs={12} md={4}>
                          <FormControlLabel
                            control={
                              <Checkbox
                                checked={item.flags?.gross_violation || false}
                                onChange={(e) =>
                                  handleFlagsChange(si, ii, 'gross_violation', e.target.checked)
                                }
                              />
                            }
                            label="Грубое нарушение при ответе Нет"
                          />
                        </Grid>
                        <Grid item xs={12} md={4}>
                          <FormControlLabel
                            control={
                              <Checkbox
                                checked={item.flags?.allow_na || false}
                                onChange={(e) =>
                                  handleFlagsChange(si, ii, 'allow_na', e.target.checked)
                                }
                              />
                            }
                            label="Возможен ответ «Не применимо»"
                          />
                        </Grid>
                      </Grid>

                      {/* Safety rule */}
                      <Box sx={{ mt: 2 }}>
                        <Typography variant="subtitle2" sx={{ mb: 1 }}>
                          Нарушение ключевого правила безопасности:
                        </Typography>
                        <FormControl fullWidth size="small">
                          <Select
                            value={item.flags?.safety_rule_id || ''}
                            onChange={(e) =>
                              handleFlagsChange(si, ii, 'safety_rule_id', e.target.value || null)
                            }
                            displayEmpty
                          >
                            <MenuItem value="">
                              Не выбрано
                            </MenuItem>
                            {safetyRules.map((rule: GlobalSafetyRule) => (
                              <MenuItem key={rule.id} value={rule.id}>
                                {rule.name} ({rule.code})
                              </MenuItem>
                            ))}
                          </Select>
                          <FormHelperText>
                            {item.flags?.safety_rule_id && 'При выборе правила — автоматически остановка работ'}
                          </FormHelperText>
                        </FormControl>
                      </Box>

                      {/* Photo requirements */}
                      <Box sx={{ mt: 2 }}>
                        <Typography variant="subtitle2" sx={{ mb: 1 }}>
                          Фото:
                        </Typography>
                        <FormControl component="fieldset">
                          <FormControlLabel
                            control={
                              <Checkbox
                                checked={!!item.flags?.photo_required_yes}
                                onChange={(e) =>
                                  handleFlagsChange(si, ii, 'photo_required_yes', e.target.checked)
                                }
                              />
                            }
                            label="Обязательно при ответе «Да»"
                          />
                          <FormControlLabel
                            control={
                              <Checkbox
                                checked={!!item.flags?.photo_required_no}
                                onChange={(e) =>
                                  handleFlagsChange(si, ii, 'photo_required_no', e.target.checked)
                                }
                              />
                            }
                            label="Обязательно при ответе «Нет»"
                          />
                          <FormHelperText>
                            Если ни один флажок не выбран — фото возможно, но не обязательно
                          </FormHelperText>
                        </FormControl>
                      </Box>

                      {/* Dependencies */}
                      <Box sx={{ mt: 2 }}>
                        <Typography variant="subtitle2" sx={{ mb: 1 }}>
                          Зависимость (автоответ):
                        </Typography>
                        {(item.dependencies || []).map((dep, di) => (
                          <Box
                            key={di}
                            sx={{ mb: 1.5, p: 1.5, bgcolor: '#f5f5f5', borderRadius: 1 }}
                          >
                            <Grid container spacing={1.5} alignItems="center">
                              <Grid item xs={12} md={5}>
                                <FormControl fullWidth size="small">
                                  <InputLabel>Главный вопрос</InputLabel>
                                  <Select
                                    value={dep.trigger_client_item_id}
                                    label="Главный вопрос"
                                    onChange={(e) =>
                                      handleDependencyChange(
                                        si,
                                        ii,
                                        di,
                                        'trigger_client_item_id',
                                        e.target.value,
                                      )
                                    }
                                  >
                                    <MenuItem value="">
                                      <em>Не выбрано</em>
                                    </MenuItem>
                                    {allItems
                                      .filter(
                                        (o) => o.clientId !== item.client_item_id,
                                      )
                                      .map((o) => (
                                        <MenuItem key={o.clientId} value={o.clientId}>
                                          {o.label}
                                        </MenuItem>
                                      ))}
                                  </Select>
                                </FormControl>
                              </Grid>
                              <Grid item xs={12} md={2}>
                                <FormControl fullWidth size="small">
                                  <InputLabel>При ответе</InputLabel>
                                  <Select
                                    value={dep.trigger_status}
                                    label="При ответе"
                                    onChange={(e) =>
                                      handleDependencyChange(
                                        si,
                                        ii,
                                        di,
                                        'trigger_status',
                                        e.target.value,
                                      )
                                    }
                                  >
                                    {TRIGGER_ANSWER_OPTIONS.map((o) => (
                                      <MenuItem key={o.value} value={o.value}>
                                        {o.label}
                                      </MenuItem>
                                    ))}
                                    {dep.trigger_status === 'na' && (
                                      <MenuItem value="na">
                                        Не применимо (любая причина)
                                      </MenuItem>
                                    )}
                                  </Select>
                                </FormControl>
                              </Grid>
                              <Grid item xs={12} md={4}>
                                <FormControl fullWidth size="small">
                                  <InputLabel>Автоматический ответ</InputLabel>
                                  <Select
                                    value={encodeAutoAnswer(
                                      dep.auto_status,
                                      dep.auto_na_subtype,
                                    )}
                                    label="Автоматический ответ"
                                    onChange={(e) =>
                                      handleDependencyChange(
                                        si,
                                        ii,
                                        di,
                                        'auto_answer',
                                        e.target.value,
                                      )
                                    }
                                  >
                                    {AUTO_ANSWER_OPTIONS.map((o) => (
                                      <MenuItem key={o.value} value={o.value}>
                                        {o.label}
                                      </MenuItem>
                                    ))}
                                  </Select>
                                </FormControl>
                              </Grid>
                              <Grid item xs={12} md={1}>
                                <IconButton
                                  size="small"
                                  color="error"
                                  onClick={() =>
                                    handleRemoveDependency(si, ii, di)
                                  }
                                >
                                  <DeleteIcon fontSize="small" />
                                </IconButton>
                              </Grid>
                            </Grid>
                          </Box>
                        ))}
                        <Button
                          size="small"
                          startIcon={<AddIcon />}
                          onClick={() => handleAddDependency(si, ii)}
                        >
                          Добавить зависимость
                        </Button>
                        <FormHelperText>
                          При выбранном ответе на главный вопрос зависимый пункт
                          получит автоматический ответ и будет заблокирован.
                        </FormHelperText>
                      </Box>
                    </CardContent>
                  </Collapse>
                </Card>
              ))}

              <Button
                variant="outlined"
                startIcon={<AddIcon />}
                onClick={() => handleAddItem(si)}
              >
                Добавить пункт
              </Button>
            </CardContent>
          </Collapse>
        </Paper>
      ))}

      <Button
        variant="outlined"
        startIcon={<AddIcon />}
        onClick={handleAddSection}
        sx={{ mb: 3 }}
      >
        Добавить раздел
      </Button>

      {/* Save button */}
      <Box sx={{ display: 'flex', justifyContent: 'flex-end', gap: 2, mb: 4 }}>
        <Button
          onClick={() => navigate('/checklists')}
        >
          Отмена
        </Button>
        <Button
          variant="contained"
          startIcon={<SaveIcon />}
          onClick={handleSave}
          disabled={loading || fetching}
        >
          {loading ? 'Сохранение...' : 'Сохранить шаблон'}
        </Button>
      </Box>
    </Box>
  );
}
