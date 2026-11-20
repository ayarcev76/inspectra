import { useState } from 'react';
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
} from '@mui/material';
import {
  Business,
  LocationOn,
  Phone,
  Person,
  ChevronRight,
  ChevronLeft,
} from '@mui/icons-material';
import { mockPlatforms } from '@/mock/platform';

interface PlatformNode {
  platform: typeof mockPlatforms[0];
  children: typeof mockPlatforms[0][];
}

function PlatformListItem({ platform, level = 0 }: { platform: typeof mockPlatforms[0]; level?: number }) {
  const [expanded, setExpanded] = useState(false);
  const hasChildren = platform.children && platform.children.length > 0;
  const paddingLeft = level * 24 + 24;

  return (
    <>
      <ListItem
        disablePadding
        sx={{
          pl: paddingLeft,
        }}
      >
        <ListItemButton
          onClick={() => hasChildren && setExpanded(!expanded)}
          sx={{
            '&:hover': { backgroundColor: '#f5f5f5' },
          }}
        >
          {hasChildren && (
            <ListItemIcon sx={{ minWidth: 0, mr: 1 }}>
              <IconButton size="small" onClick={(e) => { e.stopPropagation(); setExpanded(!expanded); }}>
                {expanded ? <ChevronLeft fontSize="small" /> : <ChevronRight fontSize="small" />}
              </IconButton>
            </ListItemIcon>
          )}
          {!hasChildren && <ListItemIcon sx={{ minWidth: 0, mr: 1 }}><Business fontSize="small" color="action" /></ListItemIcon>}
          <ListItemText
            primary={platform.name}
            primaryTypographyProps={{ fontSize: '0.875rem' }}
          />
          <Chip label={platform.code} size="small" variant="outlined" />
        </ListItemButton>
      </ListItem>
      {hasChildren && (
        <Collapse in={expanded} timeout="auto">
          {platform.children!.map((child) => (
            <PlatformListItem key={child.id} platform={child} level={level + 1} />
          ))}
        </Collapse>
      )}
    </>
  );
}

export default function PlatformsPage() {
  return (
    <Box>
      <Typography variant="h5" sx={{ fontWeight: 600, mb: 3 }}>
        Площадки
      </Typography>

      <Grid container spacing={3}>
        <Grid item xs={12} md={5}>
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Иерархия площадок
              </Typography>
            </Box>
            <Divider />
            <Box sx={{ maxHeight: 400, overflow: 'auto' }}>
              <List sx={{ py: 1 }}>
                {mockPlatforms.map((platform) => (
                  <PlatformListItem key={platform.id} platform={platform} />
                ))}
              </List>
            </Box>
          </Paper>
        </Grid>

        <Grid item xs={12} md={7}>
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Список площадок
              </Typography>
            </Box>
            <Divider />
            <TableContainer>
              <Table>
                <TableHead>
                  <TableRow>
                    <TableCell>Название</TableCell>
                    <TableCell>Код</TableCell>
                    <TableCell>Адрес</TableCell>
                    <TableCell>Контакт</TableCell>
                    <TableCell>Статус</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {mockPlatforms.map((platform) => (
                    <TableRow key={platform.id} hover>
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 500 }}>
                          {platform.name}
                        </Typography>
                        {platform.description && (
                          <Typography variant="caption" color="text.secondary">
                            {platform.description}
                          </Typography>
                        )}
                      </TableCell>
                      <TableCell>
                        <Chip label={platform.code} size="small" variant="outlined" />
                      </TableCell>
                      <TableCell>
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                          <LocationOn fontSize="small" color="action" />
                          <Typography variant="body2" color="text.secondary">
                            {platform.address}
                          </Typography>
                        </Box>
                      </TableCell>
                      <TableCell>
                        {platform.contact_person && (
                          <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                            <Person fontSize="small" color="action" />
                            <Typography variant="body2">{platform.contact_person}</Typography>
                          </Box>
                        )}
                        {platform.contact_phone && (
                          <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5, mt: 0.5 }}>
                            <Phone fontSize="small" color="action" />
                            <Typography variant="caption" color="text.secondary">
                              {platform.contact_phone}
                            </Typography>
                          </Box>
                        )}
                      </TableCell>
                      <TableCell>
                        <Chip
                          label={platform.status === 'active' ? 'Активна' : 'Неактивна'}
                          size="small"
                          color={platform.status === 'active' ? 'success' : 'default'}
                        />
                      </TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            </TableContainer>
          </Paper>
        </Grid>
      </Grid>
    </Box>
  );
}
