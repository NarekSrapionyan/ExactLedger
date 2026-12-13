import type { ReactNode } from 'react';
import { cn } from '@/lib/cn';
import { Icon } from './Icon';

export interface Column<T> {
  key: string;
  header: ReactNode;
  render: (row: T) => ReactNode;
  align?: 'left' | 'right';
  className?: string;
}

interface DataTableProps<T> {
  columns: readonly Column<T>[];
  rows: readonly T[];
  rowKey: (row: T) => string;
  /** Makes rows clickable and shows a chevron; also used by the mobile cards. */
  onRowClick?: (row: T) => void;
  /** Compact card for screens below 1024px (the mobile designs use card lists). */
  renderMobile?: (row: T) => ReactNode;
  rowClassName?: (row: T) => string | undefined;
  caption?: string;
}

/**
 * A data table with header row, hover and optional row navigation. Below 1024px it renders the
 * mobile card list when `renderMobile` is given, otherwise the table scrolls horizontally.
 */
export function DataTable<T>({ columns, rows, rowKey, onRowClick, renderMobile, rowClassName, caption }: DataTableProps<T>) {
  return (
    <>
      <div className={cn('overflow-x-auto', renderMobile && 'hidden lg:block')}>
        <table className="w-full border-collapse">
          {caption && <caption className="sr-only">{caption}</caption>}
          <thead className="border-y border-outline-variant bg-surface-container-low">
            <tr>
              {columns.map((column) => (
                <th
                  key={column.key}
                  scope="col"
                  className={cn(
                    'h-9 whitespace-nowrap px-5 font-label text-label-md text-on-surface-variant',
                    column.align === 'right' ? 'text-right' : 'text-left',
                  )}
                >
                  {column.header}
                </th>
              ))}
              {onRowClick && <th scope="col" className="w-10"><span className="sr-only">Open</span></th>}
            </tr>
          </thead>
          <tbody className="divide-y divide-outline-variant">
            {rows.map((row) => (
              <tr
                key={rowKey(row)}
                onClick={onRowClick ? () => onRowClick(row) : undefined}
                className={cn('group transition-colors duration-state-change', onRowClick && 'cursor-pointer hover:bg-surface-container-low', rowClassName?.(row))}
              >
                {columns.map((column) => (
                  <td
                    key={column.key}
                    className={cn('px-5 py-3 align-middle text-body-md text-on-surface', column.align === 'right' && 'text-right', column.className)}
                  >
                    {column.render(row)}
                  </td>
                ))}
                {onRowClick && (
                  <td className="w-10 pr-4 text-outline transition-colors duration-state-change group-hover:text-on-surface-variant">
                    <Icon name="chevron_right" size={18} />
                  </td>
                )}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {renderMobile && (
        <ul className="divide-y divide-outline-variant border-t border-outline-variant lg:hidden">
          {rows.map((row) => (
            <li key={rowKey(row)}>
              {onRowClick ? (
                <button type="button" onClick={() => onRowClick(row)} className="flex w-full items-center gap-3 px-4 py-3 text-left hover:bg-surface-container-low">
                  <div className="min-w-0 flex-1">{renderMobile(row)}</div>
                  <Icon name="chevron_right" size={18} className="text-outline" />
                </button>
              ) : (
                <div className="px-4 py-3">{renderMobile(row)}</div>
              )}
            </li>
          ))}
        </ul>
      )}
    </>
  );
}
