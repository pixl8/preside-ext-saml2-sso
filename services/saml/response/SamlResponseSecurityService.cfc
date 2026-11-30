/**
 * @singleton true
 */
component {

// CONSTRUCTOR
	/**
	 * @pendingAuthnRequestDao.inject presidecms:object:saml2_pending_authn_request
	 * @usedAssertionDao.inject       presidecms:object:saml2_used_assertion
	 *
	 */
	public any function init( required any pendingAuthnRequestDao, required any usedAssertionDao ) {
		_setPendingAuthnRequestDao( arguments.pendingAuthnRequestDao );
		_setUsedAssertionDao( arguments.usedAssertionDao );

		return this;
	}

// PUBLIC API METHODS
	public void function storeAuthnRequestId( required string requestId, numeric ttlMinutes=10 ) {
		if ( !Len( Trim( arguments.requestId ) ) ) {
			return;
		}

		var dao = _getPendingAuthnRequestDao();

		_pruneExpiredPendingAuthnRequests();

		dao.deleteData( filter={ request_id=arguments.requestId } );
		dao.insertData( {
			  request_id = arguments.requestId
			, expires    = DateAdd( "n", arguments.ttlMinutes, Now() )
		} );
	}

	public boolean function consumeAuthnRequestId( required string requestId ) {
		if ( !Len( Trim( arguments.requestId ) ) ) {
			return false;
		}

		_pruneExpiredPendingAuthnRequests();

		var deleted = _getPendingAuthnRequestDao().deleteData(
			  filter       = "request_id = :request_id and expires >= :expires"
			, filterParams = { request_id=arguments.requestId, expires=Now() }
		);

		return Val( deleted ) > 0;
	}

	public boolean function registerAssertion( required string assertionId, required any notOnOrAfter ) {
		if ( !Len( Trim( arguments.assertionId ) ) ) {
			return false;
		}

		var dao     = _getUsedAssertionDao();
		var expires = _resolveAssertionExpiry( arguments.notOnOrAfter );

		dao.deleteData(
			  filter       = "expires < :expires"
			, filterParams = { expires=Now() }
		);

		if ( dao.dataExists( filter={ assertion_id=arguments.assertionId } ) ) {
			return false;
		}

		try {
			dao.insertData( {
				  assertion_id = arguments.assertionId
				, expires      = expires
			} );
		} catch ( any e ) {
			return false;
		}

		return true;
	}

// PRIVATE HELPERS
	private void function _pruneExpiredPendingAuthnRequests() {
		_getPendingAuthnRequestDao().deleteData(
			  filter       = "expires < :expires"
			, filterParams = { expires=Now() }
		);
	}

	private date function _resolveAssertionExpiry( required any notOnOrAfter ) {
		if ( IsDate( arguments.notOnOrAfter ) ) {
			return arguments.notOnOrAfter;
		}

		return DateAdd( "n", 20, Now() );
	}

// GETTERS AND SETTERS
	private any function _getPendingAuthnRequestDao() {
		return _pendingAuthnRequestDao;
	}
	private void function _setPendingAuthnRequestDao( required any pendingAuthnRequestDao ) {
		_pendingAuthnRequestDao = arguments.pendingAuthnRequestDao;
	}

	private any function _getUsedAssertionDao() {
		return _usedAssertionDao;
	}
	private void function _setUsedAssertionDao( required any usedAssertionDao ) {
		_usedAssertionDao = arguments.usedAssertionDao;
	}

}
