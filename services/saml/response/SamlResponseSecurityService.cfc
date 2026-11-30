/**
 * @singleton true
 */
component {

// CONSTRUCTOR
	/**
	 * @cache.inject cachebox:template
	 *
	 */
	public any function init( required any cache ) {
		_setCache( arguments.cache );

		return this;
	}

// PUBLIC API METHODS
	public void function storeAuthnRequestId( required string requestId, numeric ttlMinutes=10 ) {
		if ( !Len( Trim( arguments.requestId ) ) ) {
			return;
		}

		lock name="saml2.pendingAuthnRequests" type="exclusive" timeout=5 {
			var storage = _getPendingRequestStorage();
			storage[ arguments.requestId ] = DateAdd( "n", arguments.ttlMinutes, Now() );
		}
	}

	public boolean function consumeAuthnRequestId( required string requestId ) {
		if ( !Len( Trim( arguments.requestId ) ) ) {
			return false;
		}

		lock name="saml2.pendingAuthnRequests" type="exclusive" timeout=5 {
			var storage = _getPendingRequestStorage();
			var expires = storage[ arguments.requestId ] ?: "";

			StructDelete( storage, arguments.requestId );

			return IsDate( expires ) && expires >= Now();
		}
	}

	public boolean function registerAssertion( required string assertionId, required any notOnOrAfter ) {
		if ( !Len( Trim( arguments.assertionId ) ) ) {
			return false;
		}

		var cacheKey = _assertionCacheKey( arguments.assertionId );
		var existing = _getCache().get( cacheKey );

		if ( !IsNull( existing ) ) {
			return false;
		}

		var ttlMinutes = 20;
		if ( IsDate( arguments.notOnOrAfter ) ) {
			ttlMinutes = Max( 1, DateDiff( "n", Now(), arguments.notOnOrAfter ) );
		}

		_getCache().set( cacheKey, true, ttlMinutes );

		return true;
	}

// PRIVATE HELPERS
	private struct function _getPendingRequestStorage() {
		session._saml2PendingAuthnRequests = session._saml2PendingAuthnRequests ?: {};
		_pruneExpiredPendingRequests( session._saml2PendingAuthnRequests );

		return session._saml2PendingAuthnRequests;
	}

	private void function _pruneExpiredPendingRequests( required struct storage ) {
		for( var requestId in StructKeyArray( arguments.storage ) ) {
			var expires = arguments.storage[ requestId ] ?: "";
			if ( !IsDate( expires ) || expires < Now() ) {
				StructDelete( arguments.storage, requestId );
			}
		}
	}

	private string function _assertionCacheKey( required string assertionId ) {
		return "saml2.assertion." & arguments.assertionId;
	}

// GETTERS AND SETTERS
	private any function _getCache() {
		return _cache;
	}
	private void function _setCache( required any cache ) {
		_cache = arguments.cache;
	}

}
