/**
 * Stores SP-initiated AuthnRequest IDs awaiting an IdP response.
 * Kept in the DB (not session) so SameSite=Lax ACS POSTs can still
 * correlate InResponseTo after the browser drops the session cookie.
 *
 * @nolabel        true
 * @nodatemodified true
 * @versioned      false
 */
component {
	property name="request_id" type="string" dbtype="varchar"  maxlength=255 required=true uniqueindexes="requestid";
	property name="expires"    type="date"   dbtype="datetime"               required=true indexes="expires";
}
