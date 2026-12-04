import { useState } from 'react';
import { Box, Button, LabeledList, Section, Stack } from 'tgui-core/components';
import { useBackend } from '../../backend';
import type { CommandData } from './data';
import { crewOption, EntrySelect } from './Fields';

export function Access() {
  const { act, data } = useBackend<CommandData>();
  const { roles = [], crew = [], devices = [] } = data;
  const [role, setRole] = useState('');
  const [target, setTarget] = useState('');
  const assignable = roles.filter(
    (entry) => entry.canAssign ?? entry.id !== 'captain',
  );
  const canGrant =
    assignable.some((entry) => entry.id === role) &&
    crew.some((entry) => entry.id === target);

  if (!data.canAdmin || data.adjunct) return null;

  return (
    <Stack vertical>
      <Stack.Item>
        <Section title="Назначение ролей">
          <LabeledList>
            <LabeledList.Item label="Роль">
              <EntrySelect
                options={assignable}
                value={role}
                onChange={setRole}
                placeholder="Выберите роль"
              />
            </LabeledList.Item>
            <LabeledList.Item label="Сотрудник">
              <EntrySelect
                options={crew.map(crewOption)}
                value={target}
                onChange={setTarget}
                placeholder="Выберите сотрудника"
                search
              />
            </LabeledList.Item>
          </LabeledList>
          <Box mt={1}>
            <Button.Confirm
              disabled={!canGrant}
              icon="user-plus"
              confirmContent="Подтвердить назначение"
              onClick={() => act('grant', { role, target })}
            >
              Назначить роль
            </Button.Confirm>
          </Box>
        </Section>
      </Stack.Item>
      <Stack.Item>
        <Section title="Действующие назначения">
          {roles.length ? (
            <LabeledList>
              {roles.map((entry) => {
                const members =
                  entry.members ??
                  (entry.holder
                    ? [
                        {
                          id: entry.holder,
                          name: entry.holderName || entry.holder,
                        },
                      ]
                    : []);
                return (
                  <LabeledList.Item key={entry.id} label={entry.name}>
                    {members.length ? (
                      members.map((member) => (
                        <Stack key={member.id} align="center" wrap="wrap">
                          <Stack.Item grow>{member.name}</Stack.Item>
                          {!!(entry.canAssign ?? entry.id !== 'captain') && (
                            <Stack.Item>
                              <Button.Confirm
                                icon="user-minus"
                                color="bad"
                                confirmContent="Подтвердить снятие роли"
                                onClick={() =>
                                  act('revoke', {
                                    role: entry.id,
                                    target: member.id,
                                  })
                                }
                              >
                                Снять роль
                              </Button.Confirm>
                            </Stack.Item>
                          )}
                        </Stack>
                      ))
                    ) : (
                      <Box color="label">Вакантна</Box>
                    )}
                  </LabeledList.Item>
                );
              })}
            </LabeledList>
          ) : (
            <Box color="label">Назначений пока нет.</Box>
          )}
        </Section>
      </Stack.Item>
      <Stack.Item>
        <Section title="Планшеты станции">
          {devices.length ? (
            <Stack vertical>
              {devices.map((device) => (
                <Stack.Item key={device.id} className="candystripe" p={0.75}>
                  <Stack align="center" wrap="wrap">
                    <Stack.Item grow basis="20rem" style={{ minWidth: 0 }}>
                      <Box bold>{device.name}</Box>
                      <Box color="label">
                        {device.id}
                        {device.owner ? ` · ${device.owner}` : ''}
                      </Box>
                    </Stack.Item>
                    <Stack.Item color={device.frozen ? 'bad' : 'label'}>
                      {device.frozen ? 'Заблокирован' : 'Доступен'}
                    </Stack.Item>
                    <Stack.Item>
                      <Button.Confirm
                        color={device.frozen ? 'default' : 'bad'}
                        icon={device.frozen ? 'unlock' : 'lock'}
                        confirmContent={
                          device.frozen
                            ? 'Вернуть доступ'
                            : 'Подтвердить блокировку'
                        }
                        onClick={() =>
                          act(device.frozen ? 'unfreeze' : 'freeze', {
                            id: device.id,
                          })
                        }
                      >
                        {device.frozen ? 'Разблокировать' : 'Заблокировать'}
                      </Button.Confirm>
                    </Stack.Item>
                  </Stack>
                </Stack.Item>
              ))}
            </Stack>
          ) : (
            <Box color="label">Нет зарегистрированных планшетов.</Box>
          )}
        </Section>
      </Stack.Item>
    </Stack>
  );
}
