import { Box, Dropdown } from 'tgui-core/components';
import { formatMoney } from 'tgui-core/format';
import type { CrewMember, Entry } from './data';

export const crewOption = ({ id, name, rank }: CrewMember): Entry => ({
  id,
  name: rank ? `${name} · ${rank}` : name,
});

export function EntrySelect(props: {
  options: Entry[];
  value: string;
  onChange: (value: string) => void;
  placeholder: string;
  search?: boolean;
}) {
  const { options, value, onChange, placeholder, search } = props;
  return (
    <Dropdown
      disabled={!options.length}
      displayText={options.find((entry) => entry.id === value)?.name}
      fluid
      options={options.map((entry) => ({
        value: entry.id,
        displayText: entry.name,
      }))}
      selected={value || null}
      onSelected={onChange}
      placeholder={placeholder}
      searchInput={search && options.length > 8}
      width="100%"
    />
  );
}

export function Credits(props: { value: number; signed?: boolean }) {
  const { value, signed } = props;
  return (
    <Box as="span" nowrap style={{ fontVariantNumeric: 'tabular-nums' }}>
      {signed && value > 0 ? '+' : ''}
      {formatMoney(value)} кр.
    </Box>
  );
}

export function Status(props: {
  value: string;
  states: Record<string, [string, string?]>;
}) {
  const { value, states } = props;
  const [label, color] = states[value] ?? [value, 'label'];
  return (
    <Box as="span" color={color}>
      {label}
    </Box>
  );
}
