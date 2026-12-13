import { useId, useState, type FormEvent } from 'react';
import { GUID_PATTERN } from '@/lib/ids';
import { Input } from './ui/Field';
import { Icon } from './ui/Icon';

interface FindByIdProps {
  /** What is looked up, e.g. "settlement" or "escrow hold". */
  noun: string;
  onFind: (id: string) => void;
}

/**
 * Opens a record by its ID. The API has no text search, so a pasted ID (from a support ticket,
 * an export or an integration log) is the quickest way to a specific record.
 */
export function FindById({ noun, onFind }: FindByIdProps) {
  const inputId = useId();
  const [value, setValue] = useState('');
  const [error, setError] = useState<string | null>(null);

  const submit = (event: FormEvent) => {
    event.preventDefault();
    const id = value.trim();
    if (!GUID_PATTERN.test(id)) {
      setError(`Paste the full ${noun} ID, for example 3f2b1c9e-8d4a-4b6f-9e21-5c7d8a0b1e23.`);
      return;
    }
    setError(null);
    onFind(id.toLowerCase());
  };

  return (
    <form onSubmit={submit} noValidate role="search" className="w-full sm:w-auto">
      <label htmlFor={inputId} className="sr-only">{`Open a ${noun} by ID`}</label>
      <div className="relative">
        <Icon name="search" size={16} className="pointer-events-none absolute left-2.5 top-1/2 -translate-y-1/2 text-outline" />
        <Input
          id={inputId}
          value={value}
          onChange={(event) => setValue(event.target.value)}
          placeholder={`Open ${noun} by ID`}
          invalid={Boolean(error)}
          aria-describedby={error ? `${inputId}-error` : undefined}
          className="h-8 min-w-0 pl-8 text-body-sm sm:w-72"
          autoComplete="off"
          spellCheck={false}
        />
        <button type="submit" className="sr-only">Open</button>
      </div>
      {error && <p id={`${inputId}-error`} className="mt-1.5 max-w-72 text-body-sm text-error">{error}</p>}
    </form>
  );
}
