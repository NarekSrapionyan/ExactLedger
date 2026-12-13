import type { ProfileRequest, ProfileResponse, RuleRequest, RuleResponse } from './generated/model';
import { http } from './http';

/**
 * Draft create/update calls. OpenAPI documents these operations without a success body, so the
 * generated client types them as `unknown`; the backend returns `{ id, content, publishedBy,
 * publishedAtUtc }` (docs/development/knowledge-configuration.md), typed here.
 */

export async function createProfileDraft(content: ProfileRequest): Promise<ProfileResponse> {
  return (await http.post<ProfileResponse>('/v1/fee-profiles', content)).data;
}

export async function updateProfileDraft(id: string, content: ProfileRequest): Promise<ProfileResponse> {
  return (await http.put<ProfileResponse>(`/v1/fee-profiles/${id}`, content)).data;
}

export async function createRuleDraft(content: RuleRequest): Promise<RuleResponse> {
  return (await http.post<RuleResponse>('/v1/rules', content)).data;
}

export async function updateRuleDraft(id: string, content: RuleRequest): Promise<RuleResponse> {
  return (await http.put<RuleResponse>(`/v1/rules/${id}`, content)).data;
}
