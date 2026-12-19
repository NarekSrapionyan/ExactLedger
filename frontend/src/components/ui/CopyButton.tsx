import { Fragment, useState } from 'react';
import { copyText } from '@/lib/download';
import { cn } from '@/lib/cn';
import { shortId } from '@/lib/format';
import { Icon } from './Icon';
import { useToast } from './toastContext';

/** A small icon button that copies a value (IDs, hashes, references) to the clipboard. */
export function CopyButton({ value, label = 'Copy', className }: { value: string; label?: string; className?: string }) {
  const { notify } = useToast();
  const [copied, setCopied] = useState(false);

  const copy = async () => {
    if (await copyText(value)) {
      setCopied(true);
      window.setTimeout(() => setCopied(false), 1500);
    } else {
      notify('error', 'Could not copy', 'Your browser blocked the clipboard. Select the text and copy it instead.');
    }
  };

  return (
    <button
      type="button"
      onClick={(event) => {
        event.stopPropagation();
        void copy();
      }}
      aria-label={copied ? 'Copied' : label}
      title={copied ? 'Copied' : label}
      className={cn(
        'inline-flex h-6 w-6 shrink-0 items-center justify-center rounded text-outline transition-colors duration-state-change hover:bg-surface-container hover:text-on-surface',
        copied && 'text-success hover:text-success',
        className,
      )}
    >
      <Icon name={copied ? 'check' : 'content_copy'} size={14} />
    </button>
  );
}

/** Lets a long identifier wrap only between its hyphen-separated groups. */
function breakAtHyphens(value: string) {
  return value.split('-').map((part, index) => (
    <Fragment key={index}>
      {index > 0 && <>-<wbr /></>}
      {part}
    </Fragment>
  ));
}

/** An identifier in monospace with a copy button; `short` shows the first 8 characters. */
export function IdValue({ value, short = false, className }: { value: string; short?: boolean; className?: string }) {
  return (
    <span className={cn('inline-flex max-w-full items-center gap-1', className)}>
      <span title={value} className={cn('font-mono text-mono-md', short ? 'whitespace-nowrap' : 'min-w-0')}>
        {short ? shortId(value) : breakAtHyphens(value)}
      </span>
      <CopyButton value={value} label="Copy ID" />
    </span>
  );
}
