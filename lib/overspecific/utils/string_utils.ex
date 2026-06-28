defmodule Overspecific.Utils.StringUtils do
  @moduledoc """
  String helper functions.
  """

  @doc """
  Returns true when the value is a non-empty string.

  ## Examples

      iex> Overspecific.Utils.StringUtils.present?(nil)
      false

      iex> Overspecific.Utils.StringUtils.present?("")
      false

      iex> Overspecific.Utils.StringUtils.present?("hello")
      true

  """
  @spec present?(nil | String.t()) :: boolean()
  def present?(nil), do: false
  def present?(""), do: false
  def present?(_string), do: true
end
