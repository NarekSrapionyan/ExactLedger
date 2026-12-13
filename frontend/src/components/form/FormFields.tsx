import type { InputHTMLAttributes, ReactNode } from 'react';
import { Controller, useFormContext, type FieldValues, type Path } from 'react-hook-form';
import { Field, Input, Select, Textarea } from '../ui/Field';

interface BaseProps<T extends FieldValues> {
  name: Path<T>;
  label: ReactNode;
  hint?: ReactNode;
  className?: string;
}

function useFieldError<T extends FieldValues>(name: Path<T>): string | undefined {
  const { formState, getFieldState } = useFormContext<T>();
  return getFieldState(name, formState).error?.message;
}

/** A text input bound to the surrounding react-hook-form context; `className` styles the field, `inputClassName` the input. */
export function FormInput<T extends FieldValues>({
  name,
  label,
  hint,
  className,
  inputClassName,
  ...rest
}: BaseProps<T> & { inputClassName?: string } & Omit<InputHTMLAttributes<HTMLInputElement>, 'name' | 'className'>) {
  const { register } = useFormContext<T>();
  const error = useFieldError<T>(name);
  return (
    <Field label={label} error={error} hint={hint} className={className}>
      {({ id, describedBy, invalid }) => <Input id={id} aria-describedby={describedBy} invalid={invalid} className={inputClassName} {...rest} {...register(name)} />}
    </Field>
  );
}

/**
 * A select bound to the surrounding form. It is controlled, so options that load after the form
 * was filled (accounts, regions) still show the form's value instead of the placeholder.
 */
export function FormSelect<T extends FieldValues>({ name, label, hint, className, children, disabled }: BaseProps<T> & { children: ReactNode; disabled?: boolean }) {
  const { control } = useFormContext<T>();
  const error = useFieldError<T>(name);
  return (
    <Field label={label} error={error} hint={hint} className={className}>
      {({ id, describedBy, invalid }) => (
        <Controller
          control={control}
          name={name}
          render={({ field }) => (
            <Select
              id={id}
              aria-describedby={describedBy}
              invalid={invalid}
              disabled={disabled}
              name={field.name}
              ref={field.ref}
              value={typeof field.value === 'string' ? field.value : ''}
              onChange={field.onChange}
              onBlur={field.onBlur}
            >
              {children}
            </Select>
          )}
        />
      )}
    </Field>
  );
}

/** A multi-line text area bound to the surrounding form. */
export function FormTextarea<T extends FieldValues>({ name, label, hint, className, maxLength }: BaseProps<T> & { maxLength?: number }) {
  const { register } = useFormContext<T>();
  const error = useFieldError<T>(name);
  return (
    <Field label={label} error={error} hint={hint} className={className}>
      {({ id, describedBy, invalid }) => <Textarea id={id} aria-describedby={describedBy} invalid={invalid} maxLength={maxLength} {...register(name)} />}
    </Field>
  );
}

/** A section heading inside long forms. */
export function FormSection({ title, description, children }: { title: string; description?: ReactNode; children: ReactNode }) {
  return (
    <fieldset className="flex flex-col gap-4 border-t border-outline-variant pt-5 first:border-0 first:pt-0">
      <legend className="sr-only">{title}</legend>
      <div>
        <h2 className="font-title text-title-md text-on-surface">{title}</h2>
        {description && <p className="mt-0.5 text-body-md text-on-surface-variant">{description}</p>}
      </div>
      {children}
    </fieldset>
  );
}
