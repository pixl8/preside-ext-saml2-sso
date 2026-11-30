/**
 * Stores IdP assertion IDs that have already been consumed so that
 * assertion replay can be rejected across sessions and nodes.
 *
 * @nolabel        true
 * @nodatemodified true
 * @versioned      false
 */
component {
	property name="assertion_id" type="string" dbtype="varchar"  maxlength=255 required=true uniqueindexes="assertionid";
	property name="expires"      type="date"   dbtype="datetime"               required=true indexes="expires";
}
