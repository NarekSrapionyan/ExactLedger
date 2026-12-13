import { Button } from '@/components/ui/Button';
import { Dialog } from '@/components/ui/Dialog';
import { Mono } from '@/components/ui/Layout';
import { InlineError } from '@/components/ui/States';

interface PublishDialogProps {
  title: string | null;
  pending: boolean;
  error: unknown;
  onConfirm: () => void;
  onClose: () => void;
}

/** Confirms publication: the backend re-runs the examples and the version becomes immutable. */
export function PublishDialog({ title, pending, error, onConfirm, onClose }: PublishDialogProps) {
  return (
    <Dialog
      open={title !== null}
      onClose={onClose}
      busy={pending}
      title="Publish this version"
      footer={
        <>
          <Button variant="outline" onClick={onClose} disabled={pending}>Cancel</Button>
          <Button loading={pending} onClick={onConfirm}>Publish</Button>
        </>
      }
    >
      <div className="flex flex-col gap-3">
        <Mono className="text-title-md text-on-surface">{title}</Mono>
        <p className="text-body-md text-on-surface">
          The backend validates the draft and its worked examples again and publishes it in one step. A published version cannot be edited or deleted; later changes need a new version that starts where this one ends.
        </p>
        <InlineError error={error} />
      </div>
    </Dialog>
  );
}
