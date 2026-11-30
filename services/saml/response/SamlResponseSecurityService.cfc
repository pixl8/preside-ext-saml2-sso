/**
 * @singleton true
 */
component {

// CONSTRUCTOR
	/**
	 * @assertionReplayCache.inject cachebox:samlAssertionReplayCache
	 * @sessionStorage.inject       sessionStorage
	 *
	 */
	public any function init( required any assertionReplayCache, required any sessionStorage ) {
		_setAssertionReplayCache( arguments.assertionReplayCache );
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

		var cacheKey = _assertionCacheKey( arguments.assertionId );
		var existing = _getAssertionReplayCache().get( cacheKey );

		if ( !IsNull( existing ) ) {
			return false;
		}

		var ttlMinutes = 20;
		if ( IsDate( arguments.notOnOrAfter ) ) {
			ttlMinutes = Max( 1, DateDiff( "n", Now(), arguments.notOnOrAfter ) );
		}

		_getAssertionReplayCache().set( cacheKey, true, ttlMinutes );

		return true;
	}

// PRIVATE HELPERS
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

	private string function _assertionCacheKey( required string assertionId ) {
		return "saml2.assertion." & arguments.assertionId;
	}

// GETTERS AND SETTERS
	private any function _getAssertionReplayCache() {
		return _assertionReplayCache;
	}
	private void function _setAssertionReplayCache( required any assertionReplayCache ) {
		_assertionReplayCache = arguments.assertionReplayCache;
	}

	private any function _getSessionStorage() {
		return _sessionStorage;
	}
	private void function _setSessionStorage( required any sessionStorage ) {
		_sessionStorage = arguments.sessionStorage;
	}

}
