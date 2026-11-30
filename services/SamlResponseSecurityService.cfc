/**
 * @singleton true
 */
component {

// CONSTRUCTOR
	/**
	 * @usedAssertionDao.inject presidecms:object:saml2_used_assertion
	 * @sessionStorage.inject   sessionStorage
	 *
	 */
	public any function init( required any usedAssertionDao, required any sessionStorage ) {
		_setUsedAssertionDao( arguments.usedAssertionDao );
		_setSessionStorage( arguments.sessionStorage );

		return this;
	}

// PUBLIC API METHODS
	public void function storeAuthnRequestId( required string requestId, numeric ttlMinutes=10 ) {
		if ( !Len( Trim( arguments.requestId ) ) ) {
			return;
		}

		lock name="saml2.pendingAuthnRequest.#arguments.requestId#" type="exclusive" timeout=5 {
			var storage = _getPendingRequestStorage();
			storage[ arguments.requestId ] = DateAdd( "n", arguments.ttlMinutes, Now() );
			_savePendingRequestStorage( storage );
		}
	}

	public boolean function consumeAuthnRequestId( required string requestId ) {
		if ( !Len( Trim( arguments.requestId ) ) ) {
			return false;
		}

		lock name="saml2.pendingAuthnRequest.#arguments.requestId#" type="exclusive" timeout=5 {
			var storage = _getPendingRequestStorage();
			var expires = storage[ arguments.requestId ] ?: "";

			StructDelete( storage, arguments.requestId );
			_savePendingRequestStorage( storage );

			return IsDate( expires ) && expires >= Now();
		}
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
	private date function _resolveAssertionExpiry( required any notOnOrAfter ) {
		if ( IsDate( arguments.notOnOrAfter ) ) {
			return arguments.notOnOrAfter;
		}

		return DateAdd( "n", 20, Now() );
	}

	private struct function _getPendingRequestStorage() {
		var storage = _getSessionStorage().getVar( name=_getPendingRequestSessionKey(), default={} );

		if ( !IsStruct( storage ) ) {
			storage = {};
		}

		_pruneExpiredPendingRequests( storage );

		return storage;
	}

	private void function _savePendingRequestStorage( required struct storage ) {
		_getSessionStorage().setVar( name=_getPendingRequestSessionKey(), value=arguments.storage );
	}

	private void function _pruneExpiredPendingRequests( required struct storage ) {
		for( var requestId in StructKeyArray( arguments.storage ) ) {
			var expires = arguments.storage[ requestId ] ?: "";
			if ( !IsDate( expires ) || expires < Now() ) {
				StructDelete( arguments.storage, requestId );
			}
		}
	}

	private string function _getPendingRequestSessionKey() {
		return "_saml2PendingAuthnRequests";
	}

// GETTERS AND SETTERS
	private any function _getUsedAssertionDao() {
		return _usedAssertionDao;
	}
	private void function _setUsedAssertionDao( required any usedAssertionDao ) {
		_usedAssertionDao = arguments.usedAssertionDao;
	}

	private any function _getSessionStorage() {
		return _sessionStorage;
	}
	private void function _setSessionStorage( required any sessionStorage ) {
		_sessionStorage = arguments.sessionStorage;
	}

}
