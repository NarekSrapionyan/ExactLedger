import type { ReactNode } from 'react';
import { Link, useNavigate } from 'react-router';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';

interface VersionCardProps {
  title: string;
  subtitle: ReactNode;
  published: boolean;
  /** The read-only page of this version. */
  viewTo: string;
  details?: ReactNode;
  validation?: boolean | undefined;
  canManage: boolean;
  validating: boolean;
  onEdit: () => void;
  onValidate: () => void;
  onPublish: () => void;
  onNewVersion: () => void;
}

/** One configuration version (design 08): code and version, status, examples check and actions. */
export function VersionCard(props: VersionCardProps) {
  const { title, subtitle, published, viewTo, details, validation, canManage, validating } = props;
  const navigate = useNavigate();
  return (
    <article className="rounded-md border border-outline-variant bg-surface-container-lowest p-4 sm:p-5">
      <div className="flex items-start justify-between gap-3">
        <div className="min-w-0">
          <Link to={viewTo} className="block truncate font-mono text-title-md text-on-surface hover:text-primary hover:underline">{title}</Link>
          <div className="mt-1 text-body-md text-on-surface-variant">{subtitle}</div>
        </div>
        <span className="flex shrink-0 flex-col items-end gap-1">
          {published ? <Badge>Published</Badge> : <Badge tone="warning">Draft</Badge>}
          {validation !== undefined && (validation ? <Badge tone="success" icon="check_circle">Examples pass</Badge> : <Badge tone="error" icon="error">Examples fail</Badge>)}
        </span>
      </div>
      {details && <div className="mt-3 rounded-md bg-surface-container-low p-3">{details}</div>}
      <div className="mt-4 flex flex-wrap gap-2">
        <Button variant="ghost" size="sm" icon="visibility" onClick={() => void navigate(viewTo)}>View details</Button>
        {canManage &&
          (published ? (
            <Button variant="outline" size="sm" icon="content_copy" onClick={props.onNewVersion}>New version</Button>
          ) : (
            <>
              <Button variant="outline" size="sm" icon="edit" onClick={props.onEdit}>Edit draft</Button>
              <Button variant="outline" size="sm" loading={validating} onClick={props.onValidate}>Validate</Button>
              <Button size="sm" onClick={props.onPublish}>Publish</Button>
            </>
          ))}
      </div>
      {!published && canManage && <p className="mt-3 text-body-sm text-on-surface-variant">Published versions are immutable; changes require a new version.</p>}
    </article>
  );
}
