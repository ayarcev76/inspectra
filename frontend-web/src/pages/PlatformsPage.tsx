import { useState, useEffect, useCallback } from 'react';
import {
  Paper,
  Typography,
  Box,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  Chip,
  Grid,
  Divider,
  List,
  ListItem,
  ListItemButton,
  ListItemText,
  ListItemIcon,
  Collapse,
  IconButton,
  CircularProgress,
  Alert,
} from '@mui/material';
import {
  Business,
  ChevronRight,
  ChevronLeft,
} from '@mui/icons-material';
import { getEnterprises, getDepartments, getDepartmentsTree } from '@/api/platforms';
import type { Enterprise, SubDepartment } from '@/types/platform';

function DepartmentTreeItem({
  parent_id,
  departments,
  level = 0,
}: {
  parent_id: string | null;
  departments: SubDepartment[];
  level?: number;
}) {
  const children = departments
    .filter((d) => d.parent_id === parent_id)
    .sort((a, b) => a.order_index - b.order_index);

  return (
    <>
      {children.map((dept) => (
        <DepartmentNode key={dept.id} dept={dept} departments={departments} level={level} />
      ))}
    </>
  );
}

function DepartmentNode({
  dept,
  departments,
  level = 0,
}: {
  dept: SubDepartment;
  departments: SubDepartment[];
  level?: number;
}) {
  const [expanded, setExpanded] = useState(false);
  const hasChildren = departments.some((d) => d.parent_id === dept.id);
  const paddingLeft = level * 24 + 24;

  return (
    <>
      <ListItem disablePadding sx={{ pl: paddingLeft }}>
        <ListItemButton
          onClick={() => hasChildren && setExpanded(!expanded)}
          sx={{ '&:hover': { backgroundColor: '#f5f5f5' } }}
        >
          {hasChildren && (
            <ListItemIcon sx={{ minWidth: 0, mr: 1 }}>
              <IconButton size="small" onClick={(e) => { e.stopPropagation(); setExpanded(!expanded); }}>
                {expanded ? <ChevronLeft fontSize="small" /> : <ChevronRight fontSize="small" />}
              </IconButton>
            </ListItemIcon>
          )}
          {!hasChildren && (
            <ListItemIcon sx={{ minWidth: 0, mr: 1 }}>
              <Business fontSize="small" color="action" />
            </ListItemIcon>
          )}
          <ListItemText
            primary={dept.name}
            primaryTypographyProps={{ fontSize: '0.875rem' }}
          />
        </ListItemButton>
      </ListItem>
      {hasChildren && (
        <Collapse in={expanded} timeout="auto">
          <DepartmentTreeItem parent_id={dept.id} departments={departments} level={level + 1} />
        </Collapse>
      )}
    </>
  );
}

export default function PlatformsPage() {
  const [enterprises, setEnterprises] = useState<Enterprise[]>([]);
  const [departments, setDepartments] = useState<SubDepartment[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [selectedEnterpriseId, setSelectedEnterpriseId] = useState<string | null>(null);

  const loadData = useCallback(async () => {
    try {
      setLoading(true);
      setError(null);
      const [entData, deptData] = await Promise.all([
        getEnterprises(true),
        getDepartments({ active_only: true }),
      ]);
      setEnterprises(entData);
      setDepartments(deptData);
      if (entData.length > 0 && !selectedEnterpriseId) {
        setSelectedEnterpriseId(entData[0].id);
      }
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка загрузки данных';
      setError(message);
    } finally {
      setLoading(false);
    }
  }, [selectedEnterpriseId]);

  useEffect(() => {
    loadData();
  }, [loadData]);

  const visibleDepartments = selectedEnterpriseId
    ? departments.filter((d) => d.enterprise_id === selectedEnterpriseId)
    : [];

  if (loading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
        <CircularProgress />
      </Box>
    );
  }

  return (
    <Box>
      <Typography variant="h5" sx={{ fontWeight: 600, mb: 3 }}>
        Площадки (предприятия и подразделения)
      </Typography>

      {error && (
        <Alert severity="error" sx={{ mb: 2 }}>
          {error}
        </Alert>
      )}

      <Grid container spacing={3}>
        <Grid item xs={12} md={5}>
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Иерархия подразделений
              </Typography>
            </Box>
            <Divider />

            <Box sx={{ px: 2, py: 1 }}>
              <Typography variant="body2" sx={{ mb: 1, fontWeight: 500 }}>
                Предприятие:
              </Typography>
              {enterprises.map((ent) => (
                <Chip
                  key={ent.id}
                  label={ent.name}
                  size="small"
                  variant={selectedEnterpriseId === ent.id ? 'filled' : 'outlined'}
                  onClick={() => setSelectedEnterpriseId(ent.id)}
                  sx={{ mr: 0.5, mb: 0.5 }}
                />
              ))}
              {enterprises.length === 0 && (
                <Typography variant="body2" color="text.disabled">
                  Нет предприятий
                </Typography>
              )}
            </Box>

            <Divider />

            <Box sx={{ maxHeight: 400, overflow: 'auto' }}>
              <List sx={{ py: 1 }}>
                {selectedEnterpriseId ? (
                  <DepartmentTreeItem
                    parent_id={null}
                    departments={visibleDepartments}
                  />
                ) : (
                  <ListItem>
                    <Typography variant="body2" color="text.disabled">
                      Выберите предприятие
                    </Typography>
                  </ListItem>
                )}
                {selectedEnterpriseId && visibleDepartments.length === 0 && (
                  <ListItem>
                    <Typography variant="body2" color="text.disabled">
                      Нет подразделений
                    </Typography>
                  </ListItem>
                )}
              </List>
            </Box>
          </Paper>
        </Grid>

        <Grid item xs={12} md={7}>
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Подразделения
              </Typography>
            </Box>
            <Divider />
            <TableContainer>
              <Table>
                <TableHead>
                  <TableRow>
                    <TableCell>Название</TableCell>
                    <TableCell>Предприятие</TableCell>
                    <TableCell align="center">Порядок</TableCell>
                    <TableCell>Статус</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {visibleDepartments.map((dept) => {
                    const enterprise = enterprises.find((e) => e.id === dept.enterprise_id);
                    return (
                      <TableRow key={dept.id} hover>
                        <TableCell>
                          <Typography variant="body2" sx={{ fontWeight: 500 }}>
                            {dept.name}
                          </Typography>
                        </TableCell>
                        <TableCell>
                          <Chip label={enterprise?.name || '—'} size="small" variant="outlined" />
                        </TableCell>
                        <TableCell align="center">{dept.order_index}</TableCell>
                        <TableCell>
                          <Chip
                            label={dept.is_active ? 'Активно' : 'Неактивно'}
                            size="small"
                            color={dept.is_active ? 'success' : 'default'}
                          />
                        </TableCell>
                      </TableRow>
                    );
                  })}
                  {visibleDepartments.length === 0 && (
                    <TableRow>
                      <TableCell colSpan={4} align="center">
                        <Typography variant="body2" color="text.secondary">
                          Нет подразделений
                        </Typography>
                      </TableCell>
                    </TableRow>
                  )}
                </TableBody>
              </Table>
            </TableContainer>
          </Paper>
        </Grid>
      </Grid>
    </Box>
  );
}
