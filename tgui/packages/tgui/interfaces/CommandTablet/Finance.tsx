import { useMemo, useRef, useState } from 'react';
import {
  Box,
  Button,
  Divider,
  Input,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
  Table,
} from 'tgui-core/components';
import { useBackend } from '../../backend';
import { type Budget, type CommandData, wholeNumber } from './data';
import { Credits, crewOption, EntrySelect } from './Fields';

type OpenQueue = (reference?: string, decisionOnly?: boolean) => void;
type Payment = 'transfer' | 'bonus';

export function Finance(props: {
  openOrders: OpenQueue;
  openTasks: OpenQueue;
  openHistory: () => void;
}) {
  const { openOrders, openTasks, openHistory } = props;
  const { data } = useBackend<CommandData>();
  const [payment, setPayment] = useState<Payment>();
  const { budgets = [], orders = [], tasks = [] } = data;
  const [sources, totals] = useMemo(() => {
    const sources: Budget[] = [];
    const totals = { balance: 0, reserved: 0, available: 0, spendable: 0 };
    for (const budget of budgets) {
      if (budget.canSpend) {
        sources.push(budget);
        totals.spendable += budget.available;
      }
      totals.balance += budget.balance;
      totals.reserved += budget.reserved;
      totals.available += budget.available;
    }
    return [sources, totals] as const;
  }, [budgets]);
  const orderDecisions = useMemo(
    () =>
      orders.filter(
        (order) =>
          order.canApprove ||
          (order.status === 'submitted' && order.canPropose),
      ),
    [orders],
  );
  const taskDecisions = useMemo(
    () => tasks.filter((task) => task.status === 'review' && task.canClose),
    [tasks],
  );
  const canPay = !!data.canWrite && !data.adjunct && sources.length > 0;
  const showsOtherAccounts = budgets.length > sources.length;

  if (canPay && payment) {
    return (
      <PaymentForm
        key={payment}
        payment={payment}
        sources={sources}
        close={() => setPayment(undefined)}
      />
    );
  }

  return (
    <Stack vertical>
      <Stack.Item>
        <Section
          title={
            showsOtherAccounts
              ? 'Сводка по видимым счетам'
              : 'Финансовая сводка'
          }
          buttons={
            canPay && (
              <>
                <Button
                  icon="right-left"
                  onClick={() => setPayment('transfer')}
                >
                  Перевод
                </Button>
                <Button icon="award" onClick={() => setPayment('bonus')}>
                  Премия
                </Button>
              </>
            )
          }
        >
          <Stack justify="space-between" wrap="wrap" mb={1}>
            <Stack.Item grow>
              <Summary label="Баланс" value={totals.balance} />
            </Stack.Item>
            <Stack.Item grow>
              <Summary label="В резерве" value={totals.reserved} />
            </Stack.Item>
            <Stack.Item grow>
              <Summary
                label="Свободно"
                value={totals.available}
                prominent={!showsOtherAccounts}
              />
            </Stack.Item>
            {canPay && showsOtherAccounts && (
              <Stack.Item grow>
                <Summary
                  label="Доступно к расходу"
                  value={totals.spendable}
                  prominent
                />
              </Stack.Item>
            )}
          </Stack>
        </Section>
      </Stack.Item>
      <Stack.Item>
        <Stack wrap="wrap" align="start">
          <Stack.Item grow basis="31rem" style={{ minWidth: 0 }}>
            <Section
              title="Счета"
              buttons={
                <Button icon="clock-rotate-left" onClick={openHistory}>
                  Операции
                </Button>
              }
            >
              {budgets.length ? (
                <Table>
                  <Table.Row header>
                    <Table.Cell header color="label" pb={0.75}>
                      Отдел
                    </Table.Cell>
                    <Table.Cell
                      header
                      color="label"
                      textAlign="right"
                      pb={0.75}
                    >
                      Баланс
                    </Table.Cell>
                    <Table.Cell
                      header
                      color="label"
                      textAlign="right"
                      pb={0.75}
                    >
                      Резерв
                    </Table.Cell>
                    <Table.Cell
                      header
                      color="label"
                      textAlign="right"
                      pb={0.75}
                    >
                      Свободно
                    </Table.Cell>
                  </Table.Row>
                  {budgets.map((budget) => (
                    <Table.Row key={budget.id} className="candystripe">
                      <Table.Cell
                        py={0.7}
                        pl={0.75}
                        style={{ overflowWrap: 'anywhere' }}
                      >
                        {budget.name}
                      </Table.Cell>
                      <Table.Cell textAlign="right" pl={1}>
                        <Credits value={budget.balance} />
                      </Table.Cell>
                      <Table.Cell
                        color={budget.reserved ? 'average' : 'label'}
                        textAlign="right"
                        pl={1}
                      >
                        <Credits value={budget.reserved} />
                      </Table.Cell>
                      <Table.Cell bold textAlign="right" pl={1} pr={0.75}>
                        <Credits value={budget.available} />
                      </Table.Cell>
                    </Table.Row>
                  ))}
                </Table>
              ) : (
                <Box color="label">Для вашей роли нет доступных счетов.</Box>
              )}
            </Section>
          </Stack.Item>
          {!data.adjunct && (
            <Stack.Item grow basis="16rem" style={{ minWidth: 0 }}>
              <Section title="Требуют решения">
                {!orderDecisions.length && !taskDecisions.length ? (
                  <Box color="label">
                    Нет заявок и поручений, которые ждут вашего решения.
                  </Box>
                ) : (
                  <Stack vertical>
                    {orderDecisions.length > 0 && (
                      <Stack.Item>
                        <Button
                          fluid
                          icon="boxes-stacked"
                          onClick={() => openOrders(undefined, true)}
                        >
                          Заявки · {orderDecisions.length}
                        </Button>
                        {orderDecisions.slice(0, 3).map((order) => (
                          <DecisionLink
                            key={order.id}
                            title={order.title}
                            detail={
                              order.canApprove
                                ? 'Утвердить цену'
                                : 'Подобрать товар'
                            }
                            onClick={() => openOrders(order.id)}
                          />
                        ))}
                      </Stack.Item>
                    )}
                    {taskDecisions.length > 0 && (
                      <Stack.Item>
                        <Button
                          fluid
                          icon="clipboard-check"
                          onClick={() => openTasks(undefined, true)}
                        >
                          Поручения · {taskDecisions.length}
                        </Button>
                        {taskDecisions.slice(0, 3).map((task) => (
                          <DecisionLink
                            key={task.id}
                            title={task.title}
                            detail="Проверить результат"
                            onClick={() => openTasks(task.id)}
                          />
                        ))}
                      </Stack.Item>
                    )}
                  </Stack>
                )}
              </Section>
            </Stack.Item>
          )}
        </Stack>
      </Stack.Item>
    </Stack>
  );
}

function Summary(props: { label: string; value: number; prominent?: boolean }) {
  const { label, value, prominent } = props;
  return (
    <>
      <Box color="label" mb={0.5}>
        {label}
      </Box>
      <Box bold fontSize="1.5rem" color={prominent ? 'good' : undefined}>
        <Credits value={value} />
      </Box>
    </>
  );
}

function DecisionLink(props: {
  title: string;
  detail: string;
  onClick: () => void;
}) {
  return (
    <Box mt={0.75}>
      <Button
        color="transparent"
        fluid
        ellipsis
        textAlign="left"
        tooltip={props.title}
        onClick={props.onClick}
      >
        {props.title}
      </Button>
      <Box ml={0.75} color="label">
        {props.detail}
      </Box>
    </Box>
  );
}

function PaymentForm(props: {
  payment: Payment;
  sources: Budget[];
  close: () => void;
}) {
  const { payment, sources, close } = props;
  const { act, data } = useBackend<CommandData>();
  const [account, setAccount] = useState(sources[0].id);
  const [targetType, setTargetType] = useState<'department' | 'crew'>(
    payment === 'bonus' ? 'crew' : 'department',
  );
  const [target, setTarget] = useState('');
  const [amount, setAmount] = useState('');
  const [comment, setComment] = useState('');
  const sent = useRef<{ draft: string; id: string }>(null);
  const bonus = payment === 'bonus';
  const source = sources.find((budget) => budget.id === account);
  const targets =
    targetType === 'department'
      ? (data.transferBudgets ?? []).filter((entry) => entry.id !== account)
      : (data.crew ?? [])
          .filter(
            (entry) =>
              entry.id !== data.memberId &&
              (!bonus || entry.canTask == null || entry.canTask),
          )
          .map(crewOption);
  const recipient = targets.find((entry) => entry.id === target);
  const credits = wholeNumber(amount);
  const valid =
    !!source &&
    !!recipient &&
    !!credits &&
    credits <= source.available &&
    !!comment.trim();

  const submit = () => {
    if (!valid) return;
    const fields = {
      account,
      target,
      amount: credits,
      comment: comment.trim(),
    };
    const draft = JSON.stringify({ ...fields, targetType });
    if (sent.current?.draft !== draft) {
      sent.current = {
        draft,
        id: `${Date.now()}-${Math.random().toString(36).slice(2)}`,
      };
    }
    act(payment, { ...fields, targetType, requestId: sent.current.id });
  };

  return (
    <Section
      title={bonus ? 'Премия сотруднику' : 'Перевод средств'}
      buttons={
        <Button icon="arrow-left" onClick={close}>
          К счетам
        </Button>
      }
    >
      <LabeledList>
        <LabeledList.Item label="Со счёта">
          <EntrySelect
            options={sources}
            value={account}
            onChange={(value) => {
              setAccount(value);
              if (value === target) setTarget('');
            }}
            placeholder="Выберите счёт"
          />
        </LabeledList.Item>
        {!bonus && (
          <LabeledList.Item label="Вид получателя">
            <Button
              selected={targetType === 'department'}
              onClick={() => {
                setTargetType('department');
                if (targetType !== 'department') setTarget('');
              }}
            >
              Отдел
            </Button>
            <Button
              selected={targetType === 'crew'}
              onClick={() => {
                setTargetType('crew');
                if (targetType !== 'crew') setTarget('');
              }}
            >
              Сотрудник
            </Button>
          </LabeledList.Item>
        )}
        <LabeledList.Item label="Получатель">
          <EntrySelect
            options={targets}
            value={target}
            onChange={setTarget}
            placeholder={
              targets.length ? 'Выберите получателя' : 'Нет получателей'
            }
            search
          />
        </LabeledList.Item>
        <LabeledList.Item label="Сумма, кр.">
          <Input
            width={14}
            value={amount}
            onChange={setAmount}
            placeholder="Целое число"
          />
          {source && (
            <Box inline ml={1} color="label">
              Свободно <Credits value={source.available} />
            </Box>
          )}
        </LabeledList.Item>
        <LabeledList.Item label="Основание">
          <Input
            fluid
            maxLength={240}
            value={comment}
            onChange={setComment}
            placeholder="За что перечисляются средства"
          />
        </LabeledList.Item>
      </LabeledList>
      {source && credits && credits > source.available && (
        <NoticeBox danger mt={1}>
          Недостаточно свободных средств.
        </NoticeBox>
      )}
      {!!source && !!recipient && !!credits && credits <= source.available && (
        <>
          <Divider />
          <LabeledList>
            <LabeledList.Item label="К перечислению">
              <Credits value={credits} /> · {source.name} → {recipient.name}
            </LabeledList.Item>
            <LabeledList.Item label="Остаток после операции">
              <Credits value={source.available - credits} />
            </LabeledList.Item>
          </LabeledList>
        </>
      )}
      <Box mt={1}>
        <Button.Confirm
          icon="check"
          disabled={!valid}
          confirmContent="Подтвердить перечисление"
          onClick={submit}
        >
          {bonus ? 'Выплатить премию' : 'Перевести'}
        </Button.Confirm>
      </Box>
    </Section>
  );
}
